# 🔍 Auditoria técnica completa - adguardome-tor-dns-fortress

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> **Nota de release v3.0.0 (2027-01-01):** auditoria ao vivo em produção + integração completa do **Fortress XDR Local v4.5.2** (Sysmon nativo `wevtapi.dll`, `<NetworkConnect onmatch="exclude">` operacional, JA4 streaming sem timeouts, limpeza de órfãos `llama-server.exe` com **0 MiB VRAM em repouso**, cache `Dnscache` no DNS Bypass, filtro de persistência real e anti-FP no grafo), ampliação do **Snort IDS para 76 regras** validadas com `snort -T`, purga de ACEs residuais (`S-1-5-21-...`) em `Grant-Acl` e `Set-FortressPathAcl`, **CodeQL v4 (JS + Python)** e **174 testes automatizados + 29/29 verificações ao vivo**.

> **Nota de release v2.3.0 (2026-12-21):** os achados F-01..F-31 das fases 3–4k estão empacotados na release 2.3.0 com failsafe fail-closed por padrão, ACL do Snort por escopos, mutex globais sem `Users`, DoH IPv6 no nftables e PSSA com 0 bloqueios.

> Data: 30 / 09 / 2026 · Última revisão: 18 / 12 / 2026 (v2.2.10 / v2.2.9 / 2.2.8) · Revisador: Buffy (Codebuff) · Aposentadoria: Equipe de DevOps Antigravidade · Status: **100% corrigido e verificar**

## Veredito geral
Todos os resultados críticos (C1 a C7) e melhoria (M1 a M20) foram completamente corrigidos. Os scripts PowerShell têm UTF-8 com codificação BOM e monitoramento de sintaxe passa com 0 erros em PowerShell 5.1 e 7. O modelo mestre forma 100% do tráfego DNS a montante através do proxy SOCKS5 de Tor. A arbitragem de porto 53 opera com lista branca estrita. Os clientes Node.js implementam agentes HTTP dedicados, gerenciamento de sinal e backoff; e documentação inclui políticas de segurança, riscos operacionais e changelog formal.

---

## 🔴 CRITICS (instalação ou segurança de quebra)

### C1. `install_fortress.ps1` não pode ser executado - sem BOM, PowerShell 5.1 quebra - `[CORREGIDO]`
- **solução implementada:**Tudo PowerShell (`scripts/install_fortress.ps1`, `scripts/watchdog.ps1`, `scripts/test_fortress.ps1`) scripts foram convertidos para**UTF-8 com BOM** (`0xEF, 0xBB, 0xBF`). A `bom-check` o passo foi adicionado dentro `scripts`'s GitHub Actions trabalho que valoriza automaticamente a presença do cabeçalho em cada commit.
- **Verificação:** `[System.Management.Automation.Language.Parser]::ParseFile()` executado com sucesso em PowerShell 5.1 e PS 7 sem avisos e erros (0 erros).

### C2. O modelo mestre promete Tor mas o DNS não passa por Tor - `[CORREGIDO]`
- Solução **implementada:** Na `config/AdGuardHome.template.yaml`, todas as diretivas `upstream_dns` foram atualizadas para o formato de proxy explícito:
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
As fotos literais puras foram realizadas no `bootstrap_dns` (`9.9.9.9`, `1.1.1.2`, `149.112.112.112`) e a distinção entre `http_proxy` (atualizações e listas) e `upstream_dns socks5://` (tráfego real de DNS) foi claramente documentada nos comentários do YAML.

### C3. `docs/WINDOWS_PORT_53_FIX.md` recomenda desativar `ServiceDll` de SharedAccess - quebra as funções do Windows - `[CORREGIDO]`
- Solução **implementada:**A mutação `ServiceDll = ipnathlp.dll.disabled` no `scripts/install_fortress.ps1` foi completamente eliminada. Na `docs/WINDOWS_PORT_53_FIX.md`, a Seção sobre neutralização destrutiva foi excluída e uma Seção formal da**Reversibilidade e Restauração** foi elaborada, documentando como reverter valores no Registro Windows (`%SystemRoot%\System32\ipnathlp.dll`) e porque `IcsDnsEnabled=0` com eliminação de tigres é o método claro e não invasivo.

### C4. `watchdog.ps1` mata qualquer porta 53 (exceto AdGuardHome) - `[CORREGIDO]`
- Solução **implementada:** Em `scripts/watchdog.ps1` (Seção 2.5), foi implementada uma lista branca segura de processos de sistema (`AdGuardHome`, `dnscache`, `dnsched`, `wslhost`, `wslrelay`). O cão de guarda só força a detenção (`Stop-Process -Force`) se estiver claro que o processo pertence ao `SharedAccess` (ICS) ou está ligado ao ficheiro `ipnathlp.dll`. Em qualquer outro caso, uma entrada no log é emitida sem interromper os processos do sistema.

### C5. `ai_dns_guard.js` não fecha conexões HTTP se a resposta não atingir `end` - `[CORREGIDO]`
- Solução **implementada:** Em `scripts/ai_dns_guard.js`, tanto `aghRequest` quanto `askGemini` foram refatorizados para uso de agentes dedicados `http.Agent` e `https.Agent` com `keepAlive: false` e `maxSockets: 4`. Os leitores foram adicionados ao evento `'aborted'`, destruição forçada de soquetes usando `req.destroy()` em todas as rotas de erro / timeout e manipuladores clear-off com sinalização `SIGINT` e `SIGTERM`.

### C6. `ai_dns_guard.js` continua com credenciais de texto planas do AdGuard em `.env` - `[CORREGIDO]`
- Solução **implementada:** Um analisador de variáveis de ambiente mais rigorosas que ignora linhas de comentários (`#` e `;`) e cheers em torno de jogos foi implementado. As melhores práticas de segurança foram documentadas no `SECURITY.md` e o aviso relacionado foi adicionado no `config/.env.example`.

### C7. `torrc.template` tem uma diretiva sem efeito real + valores perigosos - `[CORREGIDO]`
- Solução **implementada:** Em `config/torrc.template`, `MaxCircuitDirtiness 600` foi atualizado (prevenindo churn de circuito maciço), `ControlPort 127.0.0.1:9051` foi ativado, o procedimento de autenticação foi documentado usando `HashedControlPassword`, comentários detalhados foram adicionados para cada parâmetro e suporte `scripts/watchdog.ps1` (`Invoke-TorNewNym`) foi adicionado para rotacionar circuitos com um formulário controlado se `TOR_CONTROL_PASSWORD` foi estabelecido.

---

## IMPORTANTES 🟡 (qualidade, confiabilidade, manutenção)

### M1. O CI de fluxo de trabalho existe no seu disco, mas NÃO no GitHub - `[CORREGIDO]`
- Solução **implementada:** O fluxo de trabalho completo foi elaborado e validado no `.github/workflows/main.yml`, incluindo validação cruzada de PowerShell (5.1 e 7), verificação BOM, sintaxe JavaScript com `node --check`, análise de segurança estática e validação de modelos YAML.

### M2. O QI escaneia segredos apenas na HEAD, não histórico - `[CORREGIDO]`
- Solução **implementada:** O `gitleaks/gitleaks-action@v2` oficial com `fetch-depth: 0` foi integrado ao fluxo de trabalho da CI para realizar uma auditoria do histórico completo de compromissos em busca de desafios ou desafios.

### M3. `README.md` promete um teste 10 / 10 que falhou em uma instalação limpa - `[CORREGIDO]`
- Solução **implementada:** `scripts/test_fortress.ps1` foi atualizado para classificar módulos opcionais baseados em Node.js (`ai_dns_guard.js` e `decoy_dns.js`) com informações de pontos amarelos (`AVISO`), indicando "NUCLEO CRITÉRIO" quando os 8 serviços essenciais estão operacionais.

### M4. `watchdog.ps1` não tem limite de tempo ou gestão de erros fatal - `[CORREGIDO]`
- Solução **implementada:** O corpo do loop principal do `scripts/watchdog.ps1` foi encapsulado em blocos globais do `try/catch` para evitar quedas silenciosas. Um mecanismo de registro contínuo no `watchdog.heartbeat` e detecção de ciclos perdidos (> 10 minutos) foi adicionado durante a inicialização.

### M5. `test_fortress.ps1` não distingue entre "stop service" e "porto ocupado por outro" - `[CORREGIDO]`
- Solução **implementada:** O porto verifica 53, 9050, 5350 e SharedAccess status agora imprimir diagnósticos específicos com detalhes do FIP, nome do processo de conflito e sugestão de ação corretiva.

### M6. `decoy_dns.js` resolve sempre contra `127.0.0.1` sem verificar se AdGuard Home está vivo - `[CORREGIDO]`
- Solução **implementada:** O recurso `verifyConnectivity()` foi incorporado ao `scripts/decoy_dns.js` com até 5 retentações e recuos exponenciais (5s a 30s) antes de começar a enviar mudas, entrando em modo degradado sem saturação de logs se AdGuard Home não estivesse disponível.

### M7. `decoy_dns.js` não varia suficientemente os domínios (sua própria impressão digital) - `[CORREGIDO]`
- Solução **implementada:** O gerador foi expandido com um segundo grupo de domínios web populares (notícias `POPULAR_DOMAINS`, comércio eletrônico, streaming e tecnologia), distribuindo as consultas para uma proporção de 70% de tráfego acadêmico e científico e 30% de tráfego web geral com jitter dinâmico (20-55s).

### M8. `build_master_fortress.js` e `generate_config.js` têm rotas hardcore para `C:\AdGuardHome` - `[CORREGIDO]`
- Solução **implementada:** Todas as ferramentas do `tools/*.js` foram parametrizadas para suportar `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`, suporte a argumento de linha de comando, detecção dinâmica de seção após `user_rules` (evitando cortes rígidos por número de linha) e verificação da existência de arquivos fonte.

### M9. `config/.env.example` usa o formato INI (`[TEMPLATE]`) que `ai_dns_guard.js` não entende - `[CORREGIDO]`
- Solução **implementada:** `config/.env.example` foi homogeneizado com sintaxe padrão `CLAVE=VALOR` e a expressão de leitura regular no `scripts/ai_dns_guard.js` foi melhorada para descartar comentários e cortar comks.

### M10. `launchers/*.vbs` mira no hardcore `C:\AdGuardHome\` - `[CORREGIDO]`
- Solução **implementada:** Os três arquivos VBScript (`start_ai_guard.vbs`, `start_decoy.vbs`, `start_watchdog.vbs`) agora usam `WScript.ScriptFullName` e `Scripting.FileSystemObject` para calcular dinamicamente o caminho do script a ser executado, pesquisando tanto no diretório atual quanto nas pastas irmã (`../scripts/`).

### M11. `package.json` não tem `engines`, ou `license` bem visível, ou scripts de instalação - `[CORREGIDO]`
- Solução **implementada:** Os metadados foram atualizados no `package.json` adicionando os scripts `"engines": { "node": ">=18" }`, `test` e `test:health`, o gancho de informação `postinstall`, os campos `repository`, `bugs`, `homepage` e a licença MIT.

### M12. Sem modelos `CONTRIBUTING.md`, `SECURITY.md` e de emissão - `[CORREGIDO]`
- Solução **implementada:** `SECURITY.md` (política coordenada de divulgação e relatório privado) e `CONTRIBUTING.md` (normas de codificação, requisitos de BOM UTF-8 e convenções de compromisso) foram estabelecidos.

### M13. O wiki vive como um submódulo manual mas não está registrado como um submódulo git - `[CORREGIDO]`
- Solução **implementada:** O wiki reside em seu repositório oficial dedicado do GitHub Wiki (`adguardhome-tor-dns-fortress.wiki.git`) e permanece sincronizado e canonicamente ligado a partir do `README.md`.

### M14. `.gitignore` exclui `wiki/` mas eles também rastrear arquivos soltos - `[CORREGIDO]`
- Solução **implementada:** `.gitignore` documento com precisão a exclusão de cópias locais do wiki e impede qualquer vazamento de credenciais, arquivos de cache ou login.

### M15. Duplo e sem uma fonte única de verdade - `[CORREGIDO]`
- Solução **implementada:** O diagrama de arquitetura e modelo formal foi estabelecido no `docs/ARCHITECTURE.md` e no Wiki oficial e estabeleceu referências canônicas diretas do `README.md`.

### M16. versão em falta e changelog - `[CORREGIDO]`
- Solução **implementada:** O arquivo `CHANGELOG.md` foi criado após a especificação *Keep to Changelog* e *Versão semântica* e detalhada todas as alterações para a versão 1.0.0.

### M17. O README não menciona os riscos de GoodbyeDPI - `[CORREGIDO]`
- Solução **implementada:**A seção**"⚠️ Known Risks and Operating Limits"** foi incorporada ao `README.md`, explicando o impacto do driver WinDivert em sistemas anti-aquecimento (Vanguard, BattleEye), latência inicial das consultas de DNS por Tor e filtragem preventiva de TLDS de alto risco.

### M18. `torrc.template` em falta `UseBridges 0` explícito + `ClientTransportPlugin` - `[CORREGIDO]`
- Solução **implementada:** Diretrizes e comentários explicativos foram adicionados na `config/torrc.template` sobre como ativar pontes `obfs4` e transporte conectável para ambientes com censura estatal da rede Tor.

### M19. Os comentários do `torrc.template` não explicam porque cada valor - `[CORREGIDO]`
- Solução **implementada:** Cada parâmetro (`NumEntryGuards`, `ConnectionPadding`, `EnforceDistinctSubnets`, `AvoidDiskWrites`, `SafeLogging`) agora tem comentários técnicos detalhando sua finalidade criptográfica e operacional.

### M20. O `test_fortress.ps1` não mede a latência real através de Tor - `[CORREGIDO]`
- **Solução rejeitada:** Foi integrado ao `scripts/test_fortress.ps1` um teste de endpoint ativo `https://check.torproject.org/api/ip` através do SOCKS5, verificando em tempo real que a consulta é assistida por um nó oficial de saída Tor (`IsTor: true`).


## Anexo - Endurecimento por edição do Windows (2026-11-25)

- **Objectivo:** adaptar endurecimento nativo para Windows Home, Pro, Educação e
Enterprise sem dobrar ou enfraquecer DNS / núcleo Tor.
- **Desenho:** `scripts/windows-edition.ps1` detecta edição real por registro
e calcula um nível; `scripts/apply-edition-hardening.ps1` apenas se aplica
e salvar o status original para virá-los de volta.
- **Controlos de segurança:** AppLocker, Controle de aplicativos / WDAC, Guarda Criativa,
BitLocker, Hyper-V / Sandbox e Application Guard são de **apenas lendo**. Não sei.
bloqueio de aplicações e recursos de habilitação que podem deixar o equipamento
sem começar. Defender é um modo de auditoria, nunca um bloqueio.
- **Reversibilidade: Firewall**, registro de cliente DNS e preferências de defesa
são restaurados com `-Undo` O desinstaller executa-o automaticamente. A
status permanece se uma reversão falhar para que possa ser re-testado.
- Monitorização local do **: Perfis** Home, Pro, Educação e Empresa
testado com o modo `-DryRun` no Windows 11 Pro foi aplicado e invertido o perfil
Pro e o perfil forçado da Enterprise, a verificar o firewall, o registo DNS,
Proteção de rede, acesso controlado de pastas e regras ASR de volta às suas
valor original.
- **Limites:** em Home não tem módulos nativos para aplicar. em Educação e
ImpLocker / Creative Guard verifica que o
O sistema tem estas características. Endurecimento não substitui uma política
Intune / GPO corporativo.

## Anexo - Revisão 2.2.5: Disponibilidade e verificação do DNS (2026-12-18)

Revisão do incidente 18 / 12 / 2026 (Tor no-end entre 11: 42 e 11: 52 UTC com AdGuard Home ao vivo) e correções publicadas na versão 2.2.5.

### H1. O Failsafe não detectou "AdGuard vivo mas não resolvido" - `[CORREGIDO]`
- **Causa:** `scripts/failsafe-dns.ps1` apenas descobriu que a porta 53 / TCP estava aberta. com a ponte DoH / Tor para baixo, AdGuard Home aceitou a conexão, mas não resolveu nomes. O equipamento estava sem internet sem ativar o modo de emergência.
- Solução **implementada:** Failsecure faz uma consulta DNS real (UDP 53 a `127.0.0.1`) de nomes conhecidos. Se o AdGuard responder, mas não resolver, passe para o modo de emergência  (desactivado o DNS `1.1.1.1` / `1.0.0.1` e as regras anti- fuga). mais uma vez resolver, restaurar apenas o modo fortaleza (`127.0.0.1` + regras).
- **Verificação:** `traza: adguard_53=True adguard_resuelve=True reglas=on servicio=Running` Perfil DNS ativo `tor` (ponte DoH 127.0.0.1: 5336).

### H2. O cão de guarda não redefiniu o Tor se a saída falhou com a porta 9050 aberta - `[CORREGIDO]`
- **Causa:** `scripts/watchdog.ps1` apenas redefiniu o serviço `tor` uma vez que a porta SOCKS5 9050 foi fechada. Uma queda Tor com uma porta aberta (`Timeout SOCKS5` em `doh-bridge.log`) permaneceu inalterada.
- Solução **implementada:** se uma auditoria de ponta a ponta detecta a saída de Tor em 2 auditorias consecutivas, o cão de observação reinicia o serviço `tor` com uma espera de 5 minutos entre reiniciagens.
- **Verificação:** o cão de relógio registra `[PIPELINE HEALTHY] Tor exit + puente + AdGuard + DNS OK` a cada 5 minutos; `tor` e `AdGuardHome` como `Running`.

### H3. Programas avançados de integridade antiga sem atualização e variedade - `[CORREGIDO]`
- **Causa:** `C:\AdGuardHome` teve `install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1` e `integrity-check.ps1` em versões anteriores a 2.2.5 e o manifesto SHA-256 foi 14 / 12. A Suíte `scripts/test_fortress.ps1` deu 26 / 28: Verifique 16 (hash binário) e check 21 (hashes de escrita) estavam faltando.
- Solução **implementada:**foi atualizado para a versão do repositório (cópias `.bak-20261218-1345`), o manifesto com `integrity-check.ps1 -Create` (49 arquivos, 2.2.5) foi regenerado e `data\adguard-home.sha256` foi atualizado para o binário assinado**AdGuard Home v1.0.2** (Hash SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`). Assinatura Authenticode válida da Adcare Software Limited, impressão `32C54BF90362116E5EFE7219DABD1A5FCA64C7B9`).
- **Verificação:**`integrity-check.ps1 -Verify` → Integridade correta: 49 arquivos inalterados" `scripts/test_fortress.ps1` Suite da**28 / 28** no Windows 11 Pro DNS no `127.0.0.1`, `example.com`, `www.wikipedia.org` e `www.cloudflare.com` resolução, `example.com` HTTPS com código 200 e DoH 5336 ponte operacional.

### Provas da versão 2.2.5
- Release `v2.2.5` publicado com `fortress-v2.2.5.zip`, `SHA256SUMS` e SLSA cuidados.
- Submeter a correcção `01ba1b2` (tag `v2.2.5`) e submeter a nota de verificação `5ca42c1` a `main` CI e CodeQL em verde.
- Suíte Final: **28 / 28** em equipamento real.

## Anexo - Revisão 2.2.6. Monitorização de Snort IDS (2026-12-18)

Revisão do Snort ODS 2.9.20 produção e correção da verificação, regras e licenças do dator.

### H4. A verificação do Snort não coincidiu com as regras da Rev 3 - `[CORREGIDO]`
- **Causa:** serviço `SnortIDS`, alertas e cão de observação funcionou (0 `verify_snort.ps1` avarias), mas duas verificações deu AVSO: A regra RDP (`1000040`, Rev 3) apenas alerta o tráfego para `$LOCAL_IP:3389` e o teste os enviou para a porta de ligação. A regra WPAD TCP (`1000071`, Rev 3) procura `wpad` em `http_header` e o teste enviou `Host: facebook.com` (`/wpad.dat` cobertura por `1000072` SID). Além disso, `config/local.rules` permaneceu no Rev 2 (27 regras com acentos), enquanto `extras/snort/local.rules` teve a Rev 3 (32 regras com um IP roteador fixo).
- **Solução rejeitada:** `verify_snort.ps1` envia um pedido com `Host: wpad` (SID) `1000071`), verifica o SID `1000072` e RDP versus `$LOCAL_IP:3389` em `\Device\NPF_Loopback` (SID) `1000040`). `config/local.rules` e `extras/snort/local.rules` são idênticos: 32 Rev 3 regras em ASCII e `$GATEWAY_IP` em `1000050` / `1000051` e cópias foram implantadas em `C:\Snort\rules\local.rules` (antes de fazer backup, `snort -T` OK com 32 regras e reiniciar `SnortIDS`).

### H5. `C:\Snort\snort-notify.ps1` sem permissão para Administradores e SISTEMA - `[CORREGIDO]`
- Causa do **: O arquivo** tinha um ACL explícito apenas para `SERVICIO LOCAL:(RX)`. O observador trabalhou (corrido como `SERVICIO LOCAL`), mas o teste manual `snort-notify.ps1 -Test` falhou com o "Acesso Rejeitado" e o teste 6 do `verify_snort.ps1` deu FAIL.
- Solução **implementada:** `icacls C:\Snort\snort-notify.ps1 /reset` recupera permissões herdadas do `C:\Snort` (usuários de RX, serviço LOCAL RX, administradores de F, SISTEMA F) Os outros arquivos `C:\Snort` já tiveram ACL correto.
- **Verificação:** o teste manual push retorna `OK: Notificacion manual enviada via tor-socks5`.

### Nota de repetição (`threshold.conf`)
- O `extras/snort/threshold.append` limita cada SID por origem entre 60 e 300 s. Para executar `verify_snort.ps1` duas vezes dentro dessa janela causa SID AVIDOS invisível (não é um bug IRS). Após reiniciar o `SnortIDS` ou esperar 5 minutos, passe completo com **28 / 28 OK**.

### Provas da versão 2.2.6
- `SnortIDS` `Running`, `snort.exe` ativos, `alert.ids` crescendo, empregos `Snort_Health`, `Snort_LogRotate` e `Snort_Notify_Watcher` Isso mesmo. `integrity-check.ps1 -Verify` OK (49 ficheiros), `test_fortress.ps1` **28/28**e `verify_snort.ps1`**28 / 28 OK** (incluindo teste de impulso) `ntfy`).
- Permissão de correcção em verde `main` CI e CodeQL.

## Anexo - Revisão 2.2.7. Expandir e gerenciar (2026-12-18)

### H6. Cobertura positiva SSDP limitada e falsa - `[CORREGIDO]`
- **Causa:** o IRS tinha apenas 32 regras locais (SID `1000001` - `1000081`), sem detecção de força bruta SSH / RDP, varreduras lentas, Flood ICMP, acessos remotos, protocolos inseguros, portas de backdoor, extração ICMP, usuários-agentes e downloads HTTP. A regra `1000100` (SSDP / UPnP) também marcou o legítimo multicast local para `239.255.255.250:1900`, pois `!$HOME_NET` não incluiu o intervalo multicast.
- **Solução rejeitada:**23 novas regras (SID) `1000090` – `1000112` Rev 1) em `config/local.rules` e `extras/snort/local.rules` (56 no total) `event_filter` por origem em `extras/snort/threshold.append` e `C:\Snort\etc\threshold.conf` (60 s ou 120 s) e `HOME_NET` aumentou com `224.0.0.0/4` em `config/snort.conf.template` e `snort.conf` implantados. `snort -T` com**56 regras**.
- **Verificação:** fogo real de `1000090` (6 + SYN para `$LOCAL_IP:22` em Loopback), `1000101` (SYN para porto 4444), `1000105` (cacho de usuário-agente) e `1000110` (URI `.exe`) SSDP local já não gera alertas `1000100`.

### H7. Sem Programa Único de Gestão - `[AÑADIDO]`
- **Solução rejeitada:** `GESTOR_SNORT.cmd` (cozinheiro com UAC) e `snort-manager.ps1` (console, ASCII, menu e modo direto) `-Opcion N` com `-Lineas`, `-Sid` e `-VerifyArgs`) com 12 opções: status geral, alertas e resumo SID, regras e filtros com pesquisa SID, configuração, verificação completa, monitoramento de serviço, rotação, notificações ntfy, integridade e Suite, relatório completo `C:\Snort\log` e assistência detalhada.
- **Verificação:**opções 1-4, 10-12 menu diretamente e interativo (12 → 0) com saída correta; `verify_snort.ps1`**28 / 28 OK**.

### Provas da versão 2.2.7
- `snort -T` OK com **56 regras** `SnortIDS` `Running` `alert.ids` crescente relatório de gerente testado gerado pelo `C:\Snort\log\informe-snort-*.txt` `verify_snort.ps1` **28 / 28 OK**.
- Ativar em `main` CI e CodeQL em verde.

## Anexo - Revisão 2.2.8. `test_fortress.ps1` sem Administrador (2026-12-18)

### H8. O Suite cometeu erros falsos enquanto corria sem privilégios - `[CORREGIDO]`
- **Causa:**`scripts/test_fortress.ps1` não verificou se a sessão era um Administrador. O `C:\AdGuardHome` ACL recusou-se a ler `AdGuardHome.exe`, `Get-Acl` e `integrity-check.ps1` e o processo de ponte DoH (SYSTEM) não foi visível como um PowerShell sem elevação (por exemplo, `...\adguard dns\scripts\test_fortress.ps1`). A suíte deu**21 / 28** com erros falsos ou avisos em cheques 14 (failsafe's "No Registered" task), 16 (`Test-Path` com "Rejeitado Access" em `AdGuardHome.exe`), 20 (`Get-Acl` / Recuperação com "Invalid Operation"), 21 ("altered hashes") e 23 ("stopped bridge"). O serviço, tarefas, ponte e manifesto estavam realmente certos.
- Solução **implementada: Verificação do** Manager no início (`WindowsPrincipal.IsInRole`) Se não estiver alto, o script será relançado em uma janela elevada com UAC (`Start-Process -Verb RunAs`, `-NoExit`, `-File $PSCommandPath`) e o código devolvido 1. Se o UAC for cancelado, indique usando `COMPROBAR.cmd` ou PowerShell como administrador. Check 16 usa `$env:FORTRESS_DIR` com `C:\AdGuardHome` por padrão e `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`. Sem alterações nas outras verificações e `COMPROBAR.cmd`.
- **Implantação:** `scripts/test_fortress.ps1` atualizado para `main` (compromete `e3487c3`), copiado para `C:\AdGuardHome\test_fortress.ps1` e sincronizado para cópias de trabalho locais. `integrity-check.ps1 -Create` regenerado `fortress.manifest.json` e `config\baseline` (49 arquivos).
- **Verificação:**`test_fortress.ps1`**28 / 28**alto `integrity-check.ps1 -Verify`**49 arquivos** inalterados `snort -T` e `verify_snort.ps1` inalterados CI e CodeQL verde em `e3487c3`. O caminho sem Administrador (UAC e janela alta) não foi lançado interativamente para evitar abrir um UAC na sessão do usuário. A sintaxe com 0 erros e alto desempenho foi validada.

### Provas da versão 2.2.8.
- Estado do equipamento após alteração: `SnortIDS`, `AdGuardHome`, `tor`, `GoodbyeDPI` e `npcap` `Running` `AdGuardHome_Fortress_Failsafe` `Ready` (último resultado 0) e `AdGuardHome_Fortress_DoHBridge` `Running` tarefa `test_fortress.ps1` **28 / 28** **49 / 49** Integridade IC CodeQL Verde em `main` (`e3487c3`).

## Encerramento da auditoria v2.9 (2026-12-18)

- Privacidade **fechada por falha**: O `scripts/snort-notify.ps1` não tem um Fallback silencioso para o `https-direct` com o Active Tor apenas com o `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. Backoff da 60, `--max-time 8`, meias rotativas e `[WARN]` construída.
- **Supply Chain**: `scripts/descargar-componentes.ps1` define a versão e SHA-256 (AdGuard Home v1.0.0, Tor 16.0.4, GoodbyeDPI 0.2.2) e Authenticode válidos a partir de `AdGuardHome.exe`.
- **Segredos**: senhas por ficheiro efêmero com ACL exclusiva (sem argumentos CLI), ACL imediata em `PANEL-CREDENCIALES.txt` e `.env`. O interruptor `-SkipEnvAcl` existe como opt-in documentado de `install_fortress.ps1` para omitir apenas essa ACL.
- **Disponibilidade**: O `failsafe-dns.ps1` utiliza sonda UDP (`TimeoutMs=6500`) real, reattentações e verificação de serviço / SOCKS 9050 antes da emergência.
- **Sorrit e qualidade**: regras ajustadas, toros girados NSSM, mutex watch dog / `Snort_Health`, CI com BOM universal, bloqueador PSSA, links, versão e i18N 21 famílias em 12 idiomas.

## Fechamento da auditoria v2.2.10 (2026-12-18)

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` continha `Password:` vazio por referência residual a `$Password`. Aposentar com `$panelSecret`, depuração de memória e monitoramento de `$LASTEXITCODE` após `icacls` antes de escrever a senha.
- **`snort-notify.ps1`**: O `S-1-5-32-519` SID não existe no Windows. `.curlcfg` usa `S-1-5-18:F` (SYSTEM), `S-1-5-32-544:F` (Administradores) e `S-1-5-19:R` (SERVICE LOCAL). O arquivo será criado vazio e macio e somente escrever URL / token se `icacls` retornar 0. Se falhares, livras-te e fazes um aborto.
- **Secrets e ACL**: `instalar-todo.ps1` e `preparar-config-inicial.ps1` verificar `$LASTEXITCODE` antes de escrever segredos. `Save-NotifyEnv` aplicando o mesmo padrão.
- **Lint**: `tools/check-ps-syntax.ps1` e `tools/check-ps-param-collisions.ps1` excluem `.git`, `node_modules` e `dist`. `npm run lint:ps` sai com 0 com `node_modules` presente. PSSA e CI usam o mesmo filtro.
- **UX**: `test_fortress.ps1` adiciona `-Pause` e pausa automática em execuções interativas.
- **i18n**: `check-i18n.py` proíbe resumos, requer paridade de seção ≥ 80%, razão de comprimento / parágrafos e versão atual em `README`, `AUDITORIA`, `CHANGELOG` e `RELEASE-NOTES`. 21 / 21 famílias totalmente traduzidas para 12 idiomas e Wiki para 12 idiomas.
- **operação viva (verificada)**: `C:\AdGuardHome\AdGuardHome.exe` es**v1.0.2**(`--version`), SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`, firma `Valid` de `Adguard Software Limited` AdGuard Home**v1.0.0** (SHA-256 `538f3863...`) para pino de libertação redutível. A diferença está documentada: no disco há sinal v1.0.2 Uma nova instalação utiliza v1.0.0 verificado.
- **`VER_SNORT.exe`**: WinForms não assinados (`FileVersion 0.0.0.0`, SHA-256 `5CFD443D2A83D0A350C22A8C32FA273CB6F094C005F2E196D7679EABAE73D102`) da `jpscalero/snort-fortress` v1.1.1.1. Ele retirou-se de `C:\Snort` após o seu apoio. `COMPROBAR_SNORT.cmd` e `GESTOR_SNORT.cmd` são usados para implantação conjunta.
- **Alertas de rede**: `1000060` / `1000061` / `1000062` / `1000070` observado em `alert.ids` são sonos sintéticos de `verify_snort.ps1` e mDNS dos vizinhos da LAN (`192.168.0.93/.108/.115` e link- local IPv6 `fe80::...` de outros equipamentos). A máquina não tem IPv6 Link-local). `1000105` (Agente do Utilizador `curl`) corresponde a ensaios com `curl`. Endurecimento local é aplicado: `EnableMulticast=0` (LLMNR), `AutoDetect=0` (WPAD), `NetbiosOptions=2` em adaptadores activos e `Dnscache\Parameters\EnableMDNS=0`.
- **EOL e Hashes**: `.gitattributes` estabelece CRLF para `*.ps1`, `*.cmd` e `*.rules` Os 9 arquivos compartilhados com `C:\Snort` têm SHA-256 idênticos (`match=True`).

## Anexo — Auditoria integral 2026-12-19 (ramo de trabalho)

Revisão técnica completa no ramo `auditoria/integral-20261219` (base `52cd3ea`, versão 2.2.10 sem alteração). As alterações estão em commits locais e não foram implantadas no sistema Windows real nem publicadas remotamente.

### Defeitos confirmados e corrigidos

- **Failsafe fail-closed por padrão**: `failsafe-dns.ps1` mantém DNS local e regras anti-leak quando o AdGuard não resolve; o modo de emergência com DNS público só inicia com `-AllowEmergencyFailOpen` ou `FAILSAFE_ALLOW_FAILOPEN=1`, registra o alerta após a mudança de estado e redefine o DNS IPv6 `::1`.
- **Concorrência entre processos**: bloqueio compartilhado `Global\FortressStateLock` em failsafe, watchdog, watchdog-guard e health; mutex `Global\FortressWatchdog` e `Global\FortressFailsafe`; alterações em `AdGuardHome.yaml`, regras e serviços sob o mesmo bloqueio.
- **Alertas**: `fortress-health.ps1` e `snort-notify.ps1` validam o código HTTP 2xx, leem stdout e stderr de forma assíncrona, isolam o circuito SOCKS por envio, limpam caracteres de controle e gravam o estado de rate limit sob mutex com substituição atômica.
- **AI DNS Guard e Decoy DNS**: no modo `aggregate` nenhum domínio é enviado ou registrado em texto claro; o nome é validado antes do bloqueio, a quarentena é salva após as regras e de forma atômica; o modelo de fallback passa a `gemini-3.8-flash`; consultas chamariz usam subdomínio aleatório para contornar o cache e um resolver compartilhado.
- **Snort**: `setup-snort.ps1` implanta `threshold.conf` e registra o SHA-256 de `snort.exe`; `instalar-snort-opcional.ps1` deixa de sair com sucesso sem o serviço `SnortIDS`; `snort-logrotate.ps1` usa o mutex do serviço; `revert_snort.ps1` preserva entradas PATH posteriores; `verify_snort.ps1` testa regras HTTP em um listener local sem tráfego clearnet; a regra de vazamento DNS não exclui mais o gateway; regra DoQ 1000113 adicionada.
- **Permissões**: `data`, `logs` e `config` ficam restritos a SYSTEM e Administradores em `protect-fortress.ps1` e `repair-system.ps1`.

### Limitações e pendências

- Os testes executados são unitários e estáticos (Node, Python e análise PowerShell); não foram executados testes dinâmicos em DNS, firewall, Tor, tarefas agendadas ou Snort ao vivo. A validação na máquina real aguarda autorização e janela de manutenção.
- O Snort 2.9 não inspeciona HTTP/3 nem ECH; a extração de apex usa uma lista de sufixos comuns, não a Public Suffix List completa; as variáveis de rede do Snort são estáticas e não são recalculadas quando o IP muda por DHCP.
- A recursão direta no perfil `privacy` não oferece anonimato equivalente ao perfil `tor`.

## Anexo — Fase 3: correção forense e validação (2026-12-19)

Correções da segunda auditoria na rama `auditoria/integral-20261219` (base `8419caa`, versão 2.2.10 sem incremento). Não houve push, release nem implantação; os testes de DNS, firewall, serviços, tarefas e Snort usam simulação com mocks e diretórios temporários.

### Defeitos corrigidos e evidências

- **P0 failsafe fail-closed**: aplica e verifica regras e DNS por perfil (`tor`/`speed`/`censorship`: 7 regras base; `privacy`: 5 base e 4 específicas com as globais desativadas). Detecta regras ausentes, desativadas ou mal configuradas (ação, direção, protocolo, porta, endereços ou programa) e as recria; verifica IPv4 e IPv6; devolve sucesso, parcial ou falha (saída 0/2/1) com alertas `FAILSAFE_RESTORE_PARTIAL` e `FAILSAFE_RESTORE_FAILED`; exige resolução real após iniciar o AdGuard e envia alertas fora do bloqueio. Também corrige a leitura de `.env` com CRLF.
- **P0 ACL do repair-system**: aplica `/inheritance:r /grant:r` por arquivo e diretório sem propagar Users para `config`, `data` e `logs`; remove ACEs explícitas de Users, Authenticated e Everyone; verifica herança protegida e SIDs permitidos e sai com código 1 em caso de falha. `config`, `data` e `logs` ficam só para SYSTEM e Administradores; a raiz e `scripts` mantêm leitura para Users; arquivos novos herdam a ACL restrita.
- **P1 AI DNS Guard**: salva a quarentena somente após o AdGuard confirmar `set_rules`; erros de persistência propagam com `blockDomain` retornando falso, rollback de regras com nova tentativa e escrita atômica com backup e rollback no Windows. Valida rótulos RFC, IPs e a CLI de desbloqueio; usa a Public Suffix List real com regras exatas, curinga e exceções; e redige domínios nos logs exceto no modo `full`.
- **P1 Snort e integridade**: resolve o instalador nos layouts de repositório e implantado; retorna erro se o setup falhar, faltar NSSM ou o serviço `SnortIDS` não existir ou não iniciar; exige o sidecar SHA-256 em `verify_snort.ps1`; adiciona a tarefa `Snort_NetRefresh` a cada 15 minutos e toma o mutex do Snort e o bloqueio global durante a integração.
- **P1 concorrência e P2 dívida técnica**: mutex com DACL explícita (SYSTEM e Administradores controle total; LOCAL SERVICE Modify e Synchronize; sem Users); mutações do watchdog, ponte, porta 53, serviços e `AdGuardHome.yaml` sob bloqueio; cooldown do GoodbyeDPI de 300 s; aspas do curl convertem uma barra em duas; Decoy DNS por padrão entre 90 e 240 s; PSL real baixada e variáveis de rede do Snort recalculadas.

### Cobertura do bloqueio e limitações residuais

- **Protegidas por `Global\FortressStateLock`**: alterações de DNS e regras do failsafe, início do AdGuard e verificação de resolução real, início, parada e reinício de serviços e tarefas do watchdog, arbitragem da porta 53, atualização de `bind_hosts`, término de duplicados, recriação da tarefa guardiã, escritas do watchdog-guard e mutações de `snort-health`, `snort-logrotate` e `setup-snort`. O estado de alertas usa seu próprio mutex `Global\FortressAlertState` e o Snort toma `Global\FortressSnortService` antes do bloqueio global.
- **Fora do bloqueio por projeto**: o envio de alertas por Tor, ntfy ou Telegram ocorre após liberar o bloqueio; sondas de saúde e auditoria são somente leitura; heartbeat e rotação de logs não precisam dele; a unicidade do watchdog usa `Global\FortressWatchdog`; AI DNS Guard e Decoy não tomam o bloqueio global porque usam a API do AdGuard e arquivos atômicos; `snort-notify` usa seu próprio mutex `Global\FortressSnortNotify`.
### Anexo Fase 4 — correção forense após a auditoria de e8a597b

- **Alta corrigido**: `Snort_NetRefresh` é removido em `revert_snort.ps1`; `setup-snort.ps1` sem fallback `$PSCommandPath`, ACL restrita em `C:\Snort`, locks antes de ler/comparar, comparação de `threshold.conf` e GUID NPF, sidecar SHA-256 obrigatório.
- **Concorrência e segredos**: `.curlcfg` concede `LOCAL SERVICE:M`; mutex `Global\Fortress*` sem `BUILTIN\Users`; `fortress-analyzer.ps1` e `apply-dns-profile.ps1` usam o bloqueio global; failsafe sai 2 se o bloqueio falhar; `alert-state.json` sob mutex e atômico; `watchdog-guard.ps1` sem espera dentro do bloqueio e com sonda DNS real; `snort-logrotate.ps1` libera o mutex em `finally`.
- **ACL e integridade**: `repair-system.ps1` restringe `AdGuardHome.yaml` e logs sensíveis; `protect-fortress.ps1` verifica herança/SIDs e sai 1 em falha.
- **AI DNS Guard**: exclui nomes Decoy `d[0-9a-f]{10}.` de heurísticas e Gemini; quarentena corrompida recupera do `.bak` ou lança erro sem sobrescrever.
- **Outros**: IPv6 `::1/128` e `fe80::/10` em `HOME_NET`; `event_filter` para SIDs 1000020–1000028, 1000030, 1000080 e 1000081; Telegram registra o canal local.
### Anexo Fase 4b — correção forense focada após a auditoria de 1dba99e

- **A3 corrigido**: `C:\Snort` fica SYSTEM/Administradores Full em toda a árvore; `LOCAL SERVICE` recebe apenas RX em `bin`, `etc` e `snort-notify.ps1`, R em `notify.env` e `alert.ids`, e Modify apenas em `log\notify` e `state`. Nunca Modify em `bin\snort.exe` nem em `.ps1` executados por SYSTEM. Cada subpasta crítica é verificada com herança protegida.
- **A5 corrigido**: `fortress-analyzer.ps1` usa o próprio mutex `Global\FortressAnalyzer` (nunca o do watchdog) e depois `Global\FortressStateLock`; `apply-dns-profile.ps1` copia o backup dentro de `try...finally`.
- **B4 corrigido**: `watchdog-guard.ps1` mantém `-Verify` fora do bloqueio, mas readquire `Global\FortressStateLock` antes de `-Restore` e reinícios e libera em `finally`; se ocupado, omite a restauração e registra.
- **B13 corrigido**: `isDecoyDomain` exige que o domínio pai pertença ao pool real compartilhado com `decoy_dns.js` (`DECOY_BASE_DOMAINS`/`isKnownDecoyBase`); prefixo `d<10 hex>.` com domínio estranho não é mais decoy.
- **B12 corrigido**: as regras SID 1000050, 1000051 e 1000081 excluem `127.0.0.1` e `::1`; sem falsos positivos de loopback IPv6.
- **Parciais endurecidos**: `Assert-SnortScriptNotUserWritable` verifica o pai, `ChangePermissions`/`TakeOwnership` e rejeita SIDs diferentes de SYSTEM/Admins; `Write-FortressTextAtomic` usa backup `.bak-` transacional; `setup-snort.ps1` aborta se faltar `fortress-health.ps1` ou os bloqueios; `revert_snort.ps1` respeita `$env:FORTRESS_DIR`.
- **Testes**: os novos testes de comportamento (A3, A1, A5, B4, B12, B13) estão em `npm test`. As simulações que exigem Administrador (`health_simulation.ps1`, `acl_simulation.ps1`, ACL real do Snort) NÃO estão em `npm test`: execute com `npm run test:admin` em shell elevada. `npm test` deve passar em shell padrão não elevada; `npm run test:all` executa ambos.
- **Limitações**: a PSL ignora regras `*` internas, busca O(N) e não se atualiza automaticamente; Snort 2.9 não inspeciona HTTP/3 nem ECH; validação estática e simulada, não real.
- **Limitações residuais**: o Snort 2.9 não inspeciona HTTP/3 nem ECH; `Snort_NetRefresh` roda a cada 15 minutos, então uma mudança de DHCP pode levar até esse intervalo; o perfil `privacy` não oferece o anonimato do Tor; os testes dinâmicos são simulações e DNS, firewall, serviços e tarefas reais não foram alterados; a PSL é uma cópia baixada que deve ser atualizada; se o AdGuard estiver indisponível durante um rollback de regras do AI DNS Guard, um risco residual é registrado no log. Estas notas atualizam as limitações da seção anterior sobre PSL manual e variáveis de rede estáticas.

### Anexo Fase 4c — correção de C1 e C2 expostos pelo deploy de 4075f12

- **C1 corrigido**: `protect-fortress.ps1` constrói `$grantArgs` com cada concessão `icacls` entre parênteses, de modo que o array contém SIDs separados em vez de um único argumento concatenado; se `icacls` retornar código diferente de 0, o erro é lançado e o script termina com código 1.
- **C2 corrigido**: `setup-snort.ps1` compara os caminhos resolvidos de origem e destino de `revert_snort.ps1`; se forem iguais, registra uma mensagem `Write-Verbose` e ignora a cópia em vez de falhar.
- **Testes**: `npm test` inclui testes de comportamento C1 (concessões separadas e falha quando `icacls` é diferente de 0) e C2 (origem igual a destino sem erro); os testes usam diretórios temporários e não alteram o host.

### Anexo Fase 4d — autocópia de watchdog.ps1 e propagação do código de saída de protect-fortress

- **C1b corrigido**: `setup-snort.ps1` copia `watchdog.ps1` com `Copy-SnortRevertIfNeeded` e o novo parâmetro `FileName`; se origem e destino forem iguais, registra `Write-Verbose` e ignora a cópia em vez de falhar.
- **C3 corrigido**: `install_fortress.ps1` verifica `$LASTEXITCODE` após `protect-fortress.ps1`; em caso de falha, mostra o erro com o código e termina com esse código sem imprimir a mensagem verde.
- **Testes**: novo fixture `tests/fixtures/fase4d_c1b.ps1` (origem igual a destino sem erro e cópia quando diferem) e dois novos testes em `tests/guard.test.js`.

### Anexo Fase 4e — harden-env-acl sem Modify para o proprietário e propagação do seu exit

- **C1 corrigido**: `harden-env-acl.ps1` deixa de conceder `Modify` ao proprietário em `.env`; remove o ACE anterior do proprietário com `/remove:g` se existir e deixa apenas SYSTEM e Administradores com controle total. Verifica `$LASTEXITCODE` após cada `icacls` e sai com código 1 em caso de falha.
- **Propagação corrigida**: `install_fortress.ps1` verifica `$LASTEXITCODE` após `harden-env-acl.ps1`; em caso de falha, mostra o erro com o código e termina com esse código sem imprimir a mensagem verde.
- **Testes**: novo fixture `tests/fixtures/fase4e_c1.ps1` (ficheiro temporário com o ACE do utilizador atual, executa o script real e verifica que o ACE desaparece) e dois novos testes em `tests/guard.test.js`.

### Anexo Fase 4f — avisos de test_fortress não são falha e propagação do exit em install_fortress

- **test_fortress.ps1 corrigido**: separa os contadores `$failCount` e `$warnings`; os avisos informativos já não contam como falha. O script sai com código 0 se não houver falhas reais mesmo com avisos, e com código 1 apenas se `$failCount -gt 0`. Os testes falhados ou com erro incrementam `$failCount`.
- **install_fortress.ps1 corrigido**: verifica `$LASTEXITCODE` após `test_fortress.ps1` no passo `[6/6]`; com exit 1 mostra o erro em vermelho e termina com código 1, com outros códigos diferentes de zero propaga o código, e com exit 0 continua. Adiciona `exit 0` explícito no final para que uma instalação sem falhas reais termine com sucesso.
- **Testes**: dois novos testes estáticos em `tests/guard.test.js` verificam a separação fail/warn e o código de saída baseado em `$failCount`, e a verificação de `$LASTEXITCODE` e o `exit 0` final de `install_fortress.ps1`.

### Anexo Fase 4g — Assert-SnortScriptNotUserWritable permite RX e rejeita apenas write

- **C1 corrigido**: em `fortress-health.ps1`, a verificação do ficheiro folha de `Assert-SnortScriptNotUserWritable` agora distingue leitura de escrita; rejeita SIDs não privilegiados apenas se tiverem bits de escrita (`Write`, `Delete`, `DeleteSubdirectoriesAndFiles`, `ChangePermissions`, `TakeOwnership`, e por composição `Modify`/`FullControl`). Permite `Read`/`ReadAndExecute` e alinha-se com a verificação do diretório pai.
- **Motivo**: `C:\AdGuardHome\setup-snort.ps1` (raiz) tem `Users:RX` por desenho de `protect-fortress.ps1`; a verificação anterior rejeitava-o e causava a falha de `setup-snort.ps1` no 6a-redeploy #3.
- **Testes**: novo fixture `tests/fixtures/fase4g_a1.ps1` (A: RX aceite, B: M rejeitado, C: sem Users aceite, com `icacls` real em ficheiro temporário) e dois novos testes em `tests/guard.test.js`. O fixture `fase4b_a1.ps1` foi atualizado porque a sua asserção `Users:Read` na folha refletia o comportamento anterior (bug); o novo comportamento valida RX aceite e M rejeitado, complementado por `fase4g_a1.ps1`.

### Anexo Fase 4h — harden-env-acl por SID privilegiado e reinício de Snort_Notify_Watcher

- **C1 corrigido**: `harden-env-acl.ps1` substitui o bloco `/remove:g $owner` por uma verificação dos SIDs permitidos (`S-1-5-18`, `S-1-5-32-544`) e a remoção de ACEs não privilegiados com `/remove:g` por SID. Motivo: numa shell elevada `$owner` é `BUILTIN\Administradores` e `/remove:g` apagava o ACE recém-concedido e deixava intacto o ACE de `jpsca`.
- **setup-snort.ps1 corrigido**: após implantar `snort-notify.ps1`, se `Snort_Notify_Watcher` estiver em execução, para-o e volta a arrancá-lo. Motivo: `MultipleInstances=IgnoreNew` impedia que um redeploy carregasse o script atualizado.
- **Testes**: dois novos testes estáticos em `tests/guard.test.js` verificam o bloco por SID sem `/remove:g $owner` e o reinício de `Snort_Notify_Watcher`. A asserção obsoleta do teste da Fase 4e foi atualizada para refletir o novo comportamento.

### Anexo Fase 4i — snort-notify sem icacls sobre state como LOCAL SERVICE

- **C1 corrigido**: `snort-notify.ps1` deixa de aplicar `icacls` em `Initialize-NotifyQueue` sobre `C:\Snort\state` e `notify-queue.json`; o LOCAL SERVICE não tem WRITE_DAC nessas rotas preexistentes de SYSTEM/Administradores e o processo saía com código 1 ao arrancar. A função só cria `notify-queue.json` vazio se faltar; a ACL de `state` é mantida por `Set-FortressSnortAcl` em `setup-snort.ps1`.
- **Arranque com log**: a primeira linha de log (`Watcher snort-notify iniciado...`) é escrita antes de `Initialize-NotifyQueue`, e a chamada está em `try/catch` que registra `Write-NotifyLog 'WARN'` em caso de falha, sem terminar o processo.
- **A2 intacto**: mantém-se `icacls` sobre o `.curlcfg` temporário com `*S-1-5-19:M`.
- **Testes**: dois novos testes estáticos em `tests/guard.test.js` verificam que `Initialize-NotifyQueue` não aplica `icacls`, o `.curlcfg` com LOCAL SERVICE:M e o log antes da inicialização da fila.

### Anexo Fase 4j — P0/P1/P2 de auditoria, watcher Snort implantável e documentação

- **P0 corrigidos (F-02, F-03, F-04)**: `snort-logrotate.ps1` reaplica a ACL restrita a `alert.ids` após cada rotação (SYSTEM/Administradores Full; LOCAL SERVICE apenas leitura); `fortress-health.ps1` inclui `fortress-health.ps1` no plano e na verificação de ACL com LOCAL SERVICE:RX; `Save-NotifyQueue` usa um temporário único com GUID, ACL Modify (`*S-1-5-19:M`, sem FullControl), verifica `$LASTEXITCODE` e substitui de forma atômica removendo o temporário em erro.
- **P1 corrigidos (F-05, F-06, F-07, F-08, F-10, F-11)**: a CI executa `npm test` e remove exclusões Snort obsoletas; PSScriptAnalyzer fica em 0 regras bloqueantes (renomeado `$Profile` em `failsafe_simulation.ps1` e supressão justificada de `PSReviewUnusedParameter` para parâmetros usados em funções e mocks); `rotate-upstream.ps1` é serializado com `Global\FortressStateLock` e termina com código 2 se o bloqueio falhar; `setup-snort.ps1` aplica a ACL antes de iniciar `Snort_Notify_Watcher`, cobre os estados Ready e Running com verificação a 5 s e 30 s, adiciona trigger periódico de 5 minutos, escrita atômica de `snort.conf`, `local.rules` e `threshold.conf`, e verifica `$LASTEXITCODE` em `-RotateTopic` e `integrity-check -Create`; `snort-health.ps1` vigia estado, `LastTaskResult` e `Snort_NetRefresh`; `watchdog.ps1` filtra por nome de processo, limita tentativas com alerta após o limite e obtém os caminhos Snort da configuração; `test_fortress.ps1` adiciona a verificação 29 de Snort como AVISO opcional; `$LASTEXITCODE` é verificado em `setup-unbound.ps1`, `protect-fortress.ps1`, `protect-env-secrets.ps1` e `install_fortress.ps1`.
- **P2 corrigidos (F-12, F-13, F-14, F-15, F-17, F-18)**: os 12 `AUDITORIA` documentam que `-SkipEnvAcl` existe; `snort-notify.ps1` adiciona o tipo de `InnerException` sem segredos, equilibra `suppressedBySid` ao enfileirar e documenta `SNORT_NTFY_STRICT_TOR`; `decoy_dns.js` não conta `ENOTFOUND`/`ENODATA` como falhas consecutivas; `uninstall_fortress.ps1` remove as quatro tarefas Snort; `dns-probe.js` e `ai_dns_guard.js` usam RNG seguro.
- **Adiado para 4k**: F-10 (backoff exponencial completo do relançamento do watcher, mantendo a base de 180 s e o limite de 3 tentativas), F-16 (IPv6 DoH em nftables), F-19, F-20, F-23, F-24, F-25, F-26, F-27 e F-28 (merge, versão, push e release).
- **Testes**: `tests/guard.test.js` amplia a suíte com testes estáticos e de comportamento para F-02..F-18; `npm test` (109 testes), `lint:ps`, `PSScriptAnalyzer` sem regras bloqueantes e os validadores de configuração, links, versão, i18n e Markdown passam.

### Anexo Fase 4k — correção total pré-release

- **Bloqueantes (F-29, F-30, F-31)**: `snort-health.ps1` ignora `2147946720` (`0x800710E0`) só quando `Snort_Notify_Watcher` está `Running`; `verify_snort.ps1` é implantado por `install_fortress.ps1` e `setup-snort.ps1`; `uninstall_fortress.ps1` entra em `$scriptsToCopy` e sai das exclusões de CI, com `install_fortress.ps1` justificado.
- **Importantes (F-16, F-32, F-34, F-10, F-19)**: nftables bloqueia DoH IPv6 em 443/TCP e UDP; PSSA retira a exclusão de `PSAvoidUsingInvokeExpression`; `rotate-upstream.ps1` avisa se não conseguir escrever o estado; `watchdog.ps1` aplica backoff exponencial 180/360/720 s com limite de 3 tentativas; testes de comportamento em `tests/fixtures/fase4k_behavior.ps1`.
- **Docs (F-35, F-33, F-20)**: 109 testes reais, README com 56 regras e 29/29, e correções de tradução nas notas de versão.
- **Adiado**: F-25, F-26, F-28 e resíduos F-36 (e validação dinâmica não executada).

### Anexo Fase 4l — correções de segurança e integridade v2.3.1 (ramo fix/v2.3.1-fase4l)

- **Segurança e integridade (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24)**: `decoy_dns.js` sem efeitos colaterais ao importar; `-RefreshNetwork` do Snort fechado e validado com `snort.exe -T`; prioridade `$PSScriptRoot` e modo standalone; `snort-health.ps1` com datas ISO-8601 UTC e arrays JSON 0/1/vários no PowerShell 5.1; rollback de `revert_snort.ps1` sem manifest incoerente; regra UDP 5350; backups ACL verificáveis; segredos sem cópias `.env` em claro e com roundtrip DPAPI; parser `.env` seguro; DPAPI fail-closed (saída 4/5) e perfis tor/speed/censorship/privacy; domínios normalizados e veredicto exato `MALICIOUS`; SHA-256 obrigatório no Unbound; rotas e erros em `instalar-todo.ps1`; obfs4 sem caracteres de controlo; StateLock em `fortress-doctor.ps1 -Fix`; manifest do AdGuard Home atualizado apenas em `AdGuardHome.exe` após verificar origem, SHA-256, Authenticode, assinante, versão e cópia, com backup e rollback; nftables com UID não root, transação única, `nft --check` e `trap EXIT`.
- **Concorrência e IPv6 (A-13, A-14, A-15)**: mutex partilhado com DACL explícita, ownership por thread, reentrada controlada e dupla libertação inócua; deteção IPv6 com estados `Disabled`, `EnabledNoConnectivity`, `Operational`, `Partial` e `Unknown`, valores `0`, `0x20`, `255`, `-1`, `0xFFFFFFFF`, `null` e erro de leitura; `::1` apenas se o AdGuard escutar e resolver DNS local por IPv6.
- **Testes e CI (B-01, D-01/D-02)**: fallback de `FORTRESS_DIR` em `test_fortress.ps1`; job `windows` de CI com PowerShell 5.1, análise de sintaxe, colisões de parâmetros, PSScriptAnalyzer e testes; fixtures `fase4l_*.ps1`; 124 testes.
- **Validação e âmbito**: `npm test` (124/124), `npm run test:admin`, `npm run lint:ps` (66 `.ps1` com BOM UTF-8), sintaxe JavaScript e Bash, `validate:config`, `check:version`, `check:i18n`, `check:md`, `check:links` e `git diff --check` em verde. Alterações sem commit no ramo, sem tocar no host de produção, sem implantar nem publicar. Adiado para v2.3.2: A-08 completo, B-02, A-25, A-26, migração Docker/Snort, limpeza de backups e ficheiros antigos, limpeza massiva de `catch {}`, retradução massiva e refactorizações gerais.
