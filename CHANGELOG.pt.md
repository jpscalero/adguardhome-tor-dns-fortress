# Changelog

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

Todas as alterações notáveis deste projeto serão documentadas neste arquivo.

O formato é baseado em [Keep to Changelog](https://keepachangelog.com/es-ES/1.0.0/), e este projeto adere à versão semântica [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 2027-01-01

### Release 3.0.0 — Fortaleza DNS + Fortress XDR Local v4.5.2 + Snort 76 regras + Renovação Integral

- **Fortress XDR Local integrado (`fortress-xdr/`, v4.5.2):** código-fonte completo sem binários/modelos pesados no Git: API loopback `127.0.0.1:18443` com Bearer 256-bit, 4 motores ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) com verificação SHA-256 fail-closed (`xdr_integrity.py`), 400 regras Sigma, YARA lazy (TTL 120 s), leitor **Sysmon nativo `wevtapi.dll`** sem subprocessos PowerShell (`xdr_sysmon.py`), `<NetworkConnect onmatch="exclude">` operacional em `sysmon-fortress.xml`, sensor **JA4 em streaming** (`tshark`), detector **DNS Bypass** (Sysmon 3 vs 22 + cache `Dnscache` + deduplicação 60 s), **Memscan RWX** compatível com HVCI, **Grafo Temporal** anti-FP, filtro estrito de persistência no registro e **LLM 8B sob demanda** (`Foundation-Sec-8B` + Advogado do Diabo) com trava `_start_lock`, limpeza de órfãos `llama-server.exe` e **0 MiB VRAM em repouso**.
- **AI DNS Sentinel ampliado (`scripts/ai_dns_*.js`):** novos módulos `ai_dns_features.js` (18 sinais: DGA, phishing/homoglifos, tunneling, Fast-Flux, beaconing), `ai_dns_baseline.js`, `ai_dns_feedback.js` (allowlist respeitada), `ai_dns_llm.js` e `ai-fortress-triage.ps1`, com ponte para o Fortress XDR `:18443` e redação estrita fora de `AI_MODE=full`.
- **Snort IDS ampliado de 56 para 76 regras (`config/local.rules`, `extras/snort/local.rules` e `threshold.append`):** 20 novas regras (`SID 1000114`–`1000133`) validadas com `snort.exe -T` cobrindo vazamentos DoH TCP/UDP `443` e SNI, consultas DNS UDP superdimensionadas (tunneling), rajadas DNS TCP, vazamento `.onion`, portas C2 modernas (Cobalt Strike/Sliver/IRC), movimentação lateral (WinRM `5985/5986`, WMI/RPC `135`, SMB `445`, Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) e rajadas NTP.
- **Endurecimento ACL e estabilidade de rede:** `Grant-Acl` (`scripts/repair-system.ps1`) e `Set-FortressPathAcl` (`scripts/fortress-health.ps1`) purgam automaticamente ACEs explícitas residuais de contas locais (`S-1-5-21-...`); melhorias da Fase 4l, Watchdog v3.1 escalonado e rotação reativa em `doh-tor-bridge.js`.
- **CI/CD, CodeQL v4, documentação e Roadmap:** workflows atualizados para ações Node 24 fixadas por SHA + **CodeQL v4 (JavaScript + Python)**, **174 testes automatizados** (`140` guard + `11` IA + `3` admin + `20` XDR pytest), renovação completa em 12 idiomas de `README`, `ARCHITECTURE`, `THREAT-MODEL`, `ROADMAP-5.0.0`, `SNORT_WINDOWS_INTEGRATION`, `AUDITORIA`, `RELEASE-NOTES` e Wiki do GitHub, além de **28 RFC Issues (`#6`–`#33`)**, **5 Milestones** e `tools/sync-github-project.ps1`.

## [2.3.0] - 2026-12-21

### Versão 2.3.0 — auditoria integral 3–4k

- **Resumo executivo**: consolida as fases de auditoria integral 3, 4 e 4b–4k (mais de 12 commits, de `1dba99e` a `87e2f21`) sobre a base 2.2.10, com privacidade fail-closed, ACL do Snort por escopos, bloqueios globais sem `Users`, DoH IPv6 no nftables e documentação em 12 idiomas.
- **Bloqueios resolvidos (F-01..F-31, por categoria)**: segurança e privacidade (fail-closed por padrão, verificação HTTP 2xx, saneamento de cabeçalhos, isolamento SOCKS); concorrência e bloqueios (`Global\FortressStateLock`, watchdog, analisador e failsafe); permissões e implantação (ACL estrita verificada, `$LASTEXITCODE` verificado, `verify_snort.ps1` e `uninstall_fortress.ps1` implantados); Snort (threshold, mutex, regras e falsos positivos); e qualidade (CI, PSSA, i18n anti-stub e validadores).
- **Mudanças de comportamento**: o failsafe é fail-closed por padrão e a emergência exige `FAILSAFE_ALLOW_FAILOPEN=1`; a ACL de `C:\Snort` é aplicada por escopos com RX nos scripts; os mutex globais removem `Users`; `nftables-fortress.sh` bloqueia DoH IPv6 em 443 TCP/UDP; `install_fortress.ps1` e `setup-snort.ps1` implantam `verify_snort.ps1` e `uninstall_fortress.ps1`; o PSScriptAnalyzer fica com 0 bloqueios.
- **Novos arquivos**: `config/public_suffix_list.dat` (PSL real para o centinela) e `verify_snort.ps1` implantado em `C:\AdGuardHome` e `C:\Snort`.
- **Adiados pós-release**: F-25 (digests Docker), F-26 (riscos inerentes), F-36 (limpeza do host) e 4k-mini-3 (4 observações menores).

## [2.2.10] - 2026-12-18

### Fases 4–4j — auditoria integral, watcher Snort implantável e documentação (2026-12-20)

- **Fase 4 (`1dba99e`)**: correção forense dos defeitos da auditoria `e8a597b`: failsafe por perfil, ACL estrita em `repair-system.ps1` e `protect-fortress.ps1`, IPv6 no failsafe, `event_filter` Snort e documentação das 7 regras base em 12 idiomas.
- **Fase 4b (`4075f12`)**: correção focada: bloqueio próprio `Global\FortressAnalyzer` separado do watchdog, `fortress-health.ps1` e bloqueios obrigatórios em `setup-snort.ps1`, e plano de ACL Snort por âmbitos.
- **Fase 4c (`2cb25ea`)**: `protect-fortress.ps1` constrói os argumentos de `icacls` com permissões separadas e propaga o código de saída; `setup-snort.ps1` evita a autocópia de `revert_snort.ps1`.
- **Fase 4d (`bfaf825`)**: autocópia de `watchdog.ps1` via `Copy-SnortRevertIfNeeded -FileName`; `install_fortress.ps1` propaga o código de saída de `protect-fortress.ps1`.
- **Fase 4e (`4302a87`)**: `harden-env-acl.ps1` não concede Modify ao proprietário, remove o seu ACE e verifica `$LASTEXITCODE`; `install_fortress.ps1` propaga o código de saída.
- **Fase 4f (`e445c48`)**: `test_fortress.ps1` separa falhas e avisos, e a sua saída depende apenas de `$failCount`; `install_fortress.ps1` verifica a saída e termina com `exit 0` explícito.
- **Fase 4g (`81e22e5`)**: `Assert-SnortScriptNotUserWritable` permite RX e rejeita apenas permissões de escrita de SIDs não privilegiados.
- **Fase 4h (`73c30ac`)**: `harden-env-acl.ps1` remove ACEs por SID privilegiado e é agnóstico à elevação; `setup-snort.ps1` reinicia `Snort_Notify_Watcher` após implantar o script atualizado.
- **Fase 4i (`7a3744f`)**: `snort-notify.ps1` não aplica `icacls` em `state` nem na fila como LOCAL SERVICE; escreve o log de arranque antes de inicializar a fila e captura a falha com `WARN`.
- **Fase 4j (este ramo)**: correções P0/P1/P2 (F-02..F-15, F-17, F-18): ACL de `alert.ids` após rotação, `fortress-health.ps1` na ACL com RX, fila atômica com Modify, CI com `npm test`, PSSA sem regras bloqueantes, bloqueio em `rotate-upstream.ps1`, watcher iniciado após a ACL com Ready/Running e trigger de 5 min, vigilância das tarefas Snort, `$LASTEXITCODE` em ACL e integridade, `InnerException` sem segredos, contador `suppressedBySid` equilibrado, `decoy_dns.js` sem contar `ENOTFOUND`/`ENODATA`, desinstalação das tarefas Snort e RNG seguro; documentação em 12 idiomas e 109 testes. Adiado para 4k: F-16, F-19, F-20, F-23..F-28 e o backoff exponencial completo.
- **Fase 4l (este ramo)**: correções v2.3.1 (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-13, A-14, A-15, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24, B-01 e D-01/D-02): `decoy_dns` sem efeitos ao importar, `-RefreshNetwork` fechado com `snort.exe -T`, IPv6 com estados e `::1` efetivo, mutex com ownership, backups ACL e segredos DPAPI fail-closed, manifest seletivo do AdGuard Home com backup e rollback, nftables atómico com `nft --check`, CI Windows e 124 testes. Adiado para v2.3.2: A-08, B-02, A-25, A-26 e refactorizações.
- **Fase 4k (este ramo)**: F-29/F-30/F-31 (implantação de `verify_snort.ps1` e `uninstall_fortress.ps1`, falso positivo `2147946720` só com watcher Running), F-16 (DoH IPv6 no nftables), F-32 (PSSA sem exclusão de `Invoke-Expression`), F-34 (avisos ao escrever estado), F-10 (backoff exponencial 180/360/720 s), F-19 (testes de comportamento), F-33/F-35/F-20 (docs 12 idiomas, 56 regras, 29/29, 109 testes). Adiado: F-25, F-26, F-28 e F-36.


### Fase 3 — correção forense e validação (2026-12-19)

- **Failsafe e ACL**: regras verificadas por perfil e configuração, DNS IPv4/IPv6 com estados sucesso, parcial e falha, alertas fora do bloqueio, resolução real após iniciar o AdGuard, leitura CRLF de `.env` e ACLs estritas verificadas em `repair-system.ps1` para `config`, `data` e `logs`.
- **AI DNS Guard, Snort e concorrência**: quarentena após `set_rules` com rollback e escrita atômica, validação RFC e PSL real, logs redigidos, instalação do Snort nos dois layouts com falha explícita sem serviço, sidecar SHA-256 obrigatório, `Snort_NetRefresh` a cada 15 minutos, mutex com DACL explícita e cooldown do GoodbyeDPI.
- **Dívida técnica e testes**: aspas do curl corrigidas, Decoy DNS com menos ruído (90–240 s por padrão), variáveis de rede do Snort dinâmicas e 59 testes Node com simulações de AI Guard, failsafe, mutex, ACL e layouts Snort em `tests/fixtures`.

### Corrigido (auditoria encerrada)

- **`scripts/asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` Eu escrevi `Password:` vazio porque a linha 164 ainda estava usando `$Password` (eliminado da migração para `-InputFile`). Agora use `$panelSecret`, limpar a variável em memória logo após escrever o arquivo e verificar `$LASTEXITCODE` após `icacls` (se o ACL falhar, excluir o arquivo e abortar antes de escrever a senha).
- **`scripts/snort-notify.ps1`**: Substituído `S-1-5-32-519` SID inexistente por `S-1-5-32-544:F` (Administradores) no ACL do arquivo de tempo `.curlcfg`. O arquivo é criado vazio, com `icacls` e somente URL / token se `$LASTEXITCODE` for 0. Caso contrário, é excluído e devolvido `acl-failed`. `Save-NotifyEnv` também verifica ACL antes de escrever `notify.env`.
- **`scripts/instalar-todo.ps1` e `scripts/preparar-config-inicial.ps1`**: Qualquer chamada para `icacls` sobre arquivos efêmeros ou `.env` verifica `$LASTEXITCODE` antes de escrever segredos.
- **`tools/check-ps-syntax.ps1` e `tools/check-ps-param-collisions.ps1`**: eles excluem `.git`, `node_modules` e `dist` e assim `npm run lint:ps` retorna 0 com dependências instaladas. O QI aplica o mesmo filtro em parseus, BOM e PSScriptAnalyzer.
- **`scripts/test_fortress.ps1`**: novo parâmetro `-Pause` e pausa final automática em execuções interativas (fora do `COMPROBAR.cmd` / npm) para ler o resumo 28 / 28 antes que a janela elevada seja fechada.
- **`tools/check-i18n.py` anti-stub**: Proibição de Marcas Sumárias, Requer Paridade de Seção `##` (≥ 80%), comprimento e parágrafos reais versus Espanhol e verifica que `README`, `AUDITORIA`, `CHANGELOG` e `RELEASE-NOTES` foram anunciados com a versão atual em todos os 12 idiomas.
- **traduções completas**: Substituído 36 Resumos `de` / `el` / `sv` por traduções completas das 12 famílias e variantes atualizadas `fr` / `zh` / `ru` / `pt` / `pl` / `it` / `ar` congelado em 2.2.3 `README.en.md` recomenda `INSTALAR-TODO.cmd`; `AUDITORIA*.md` actualizado para v2.2.10.
- **Wiki**: 12 idiomas completos para todas as páginas técnicas (sem a capa de resumo de 22 linhas) com barra selecionada, Sereia e links internos válidos.
- **Paridade e operação**: `.gitattributes` sets `*.ps1`, `*.cmd` e `*.rules` no CRLF e no SHA-256 Hashes do `C:\Snort` correspondem 100% com o Rep. `VER_SNORT.exe` (Visor WinForms do `jpscalero/snort-fortress` v1.1.0, sem assinatura) foi retirado do `C:\Snort` após backstopping e documento. Manipulador reformado com `C:\AdGuardHome\AdGuardHome.exe` v1.0.2 (sinal válido da Adcare Software Limited) e documentar a diferença com um pino instalador v1.0.0.

## [2.2.9] - 2026-12-18

### Corrigido (segurança e privacidade)

- O **`scripts/snort-notify.ps1` falhou - fechou o**: com o Active `ViaTor` já não faz com que o `https-direct` fique silencioso (na verdade, fuga de IP para o `ntfy`). Envio direto requer `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1` explícito Se Tor falhar, `[WARN]` com código e eventos pendentes com reattempt limitado (`--max-time 8`), Credencial Randomizada Socks (`IsolateSOCKSAuth`) e resfriamento 60 g são registrados com um código e evento pendentes. `config/.env.example` documento `SNORT_NTFY_STRICT_TOR=1`.
- **Cryptographicly checked (`scripts/descargar-componentes.ps1`)**: Versões reportadas e SHA-256 (AdGuard Home v1.0.0, Tor Expert Bundy 16.0.4, GoodbyeDPI 0.2.2) e validação Authenticode do `AdGuardHome.exe` (`Adguard Software Limited`) mais firme antes de retirar ou implantar Qualquer discrepância aborta com o código 1.
- **Zero Comandos online ocultos**: `instalar-todo.ps1`, `asistente-adguard.ps1` e `preparar-config-inicial.ps1` recebem uma senha de arquivo efêmero com ACL `SYSTEM` / `Administradores` destruída em `finally`. `PANEL-CREDENCIALES.txt` e `.env` nascem com LCA restrita. Remove `-SkipEnvAcl`.
- **Estabilidade (`scripts/failsafe-dns.ps1`)**: DNS UDP real com `TimeoutMs=6500` (maior que `upstream_timeout`), várias rodadas com `ProbeAttempts` / `ProbeDelaySeconds` e verificação de serviço extra e SOCKS 9050 antes de abrir regras anti-escape.
- **Snort unificado**: `1000103` (`dsize:>512`) e `1000110` - `1000112` (`pcre` regras ligadas à extensão real) `snort-logrotate.ps1` purga login NSSM (conserva 10) e quebrado `snort-notify.log` mutex `Global\FortressSnortService` entre `watchdog.ps1` e `snort-health.ps1` `setup-snort.ps1` registos `Snort_Health` e `AdminOnly=1` em Npcap `extras/snort/*` são `scripts/` embalagens `verify_snort.ps1` e `snort-manager.ps1` alinhado com `jpscalero/snort-fortress` v1.1.0.
- **CI e PSSA**: Universal BOM UTF-8, `PSAvoidUsingPlainTextForPassword` / `PSAvoidAssignmentToAutomaticVariable` / `PSPossibleIncorrectComparisonWithNull` / `PSReviewUnusedParameter` em 0, `tools/check-version.py`, `tools/check-links.py` e `tools/check-i18n.py` integrado.
- **Documentação:**Links reagidos (`ROADMAP`, `LIMITS`), versão consistente 2.2.9 e**cobrem 12 idiomas** nas 21 famílias documentais e no Wiki.

## [2.2.8] - 2026-12-18

### Corrigido

- **`scripts/test_fortress.ps1` sem Administrador produziu erros falsos (comprometer `e3487c3`)**: Quando executado a partir de um console PowerShell não-elevado, o ACL protegido do `C:\AdGuardHome` não leu e consultou com "Acesso Rejeitado" e o Suite marcou 21 / 28, mesmo que o equipamento estivesse bem (AVSO no check 14 "Tarefa falha segura" sem tarefas detectáveis). ERRO no check 16 como eles verificam `AdGuardHome.exe` ERROR no check 20 em `Get-Acl` / recuperação falhou no check 21 com "movimentos alterados" falhou no check 23 com "stop bridge"). Agora o script verifica se ele é executado como um Administrador (`WindowsPrincipal.IsInRole`) e se não, re-reaja em uma janela elevada com UAC (`Start-Process -Verb RunAs`, `-NoExit` para preservar a saída) e termina com o código 1. Se uma elevação for cancelada, indica utilizar `COMPROBAR.cmd` ou PowerShell como administrador. Check 16 usa `$env:FORTRESS_DIR` (por padrão `C:\AdGuardHome`) e `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` para evitar um aborto com permissão. Sem alterações para outras verificações e `COMPROBAR.cmd`.

### Verificar

- **Equipamento real (2026-12-18)**: com script alto, `test_fortress.ps1`**28 / 28**e `integrity-check.ps1 -Verify`**49 arquivos inalterados** `integrity-check.ps1 -Create` regeneraram `fortress.manifest.json` e `config\baseline` após a implantação `C:\AdGuardHome\test_fortress.ps1`. CI e CodeQL verde em `main` (`e3487c3`).

## [2.2.7] - 2026-12-18

### Adicionado

-  **23 novas regras locais (`SID 1000090` – `1000112` Rev (1)**: Força bruta SSH (`1000090`) e PDR (`1000091`), varredura de portas comuns (`1000092`), SYN (`1000093`) e Inundações ICMP (`1000094`) contra a máquina protegida, acesso remoto de fora da LAN (`1000095`); Despesas com a Internet por Telnet (`1000096`), FTP (`1000097`), SMB (`1000098`), RDP (`1000099`), SSDP / UPnP (`1000100`) e VNC (`1000104`); porta traseira / saída C2 (`1000101`) e entradas (`1000102`); alta (`1000103`); usuários `curl` (`1000105`), `wget` (`1000106`), PowerShell (`1000107`), `python-requests` (`1000108`) e `Go-http-client` (`1000109`); downloads `.exe` (`1000110`), `.ps1` (`1000111`) e `.bat` (`1000112`) por HTTP. Total:**55 regras** em `config/local.rules` e `extras/snort/local.rules`.
- **Snort IDS Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: programa de console com 12 opções (status, alertas, regras e busca por SID, configuração, verificação, serviço, rotação, notificações ntfy, integridade, relatório completo, tarefas e ajuda detalhada) e `-Opcion N` diretamente com `-Lineas`, `-Sid` e `-VerifyArgs`.
- Filtros anti- ruído **para novas regras**: `extras/snort/threshold.append` e `C:\Snort\etc\threshold.conf` limitam cada novo DAI por fonte (60 g para `1000090` - `1000095`, 120 g para `1000096` - `1000112`).
- **Multicast local em `HOME_NET`**: `config/snort.conf.template` usa `[__HOME_NET__,127.0.0.1/32,224.0.0.0/4]` para que o SSDP / UPnP da LAN não coincida com `!$HOME_NET` e não marque a regra `1000100`.

### Corrigido

- **SSDP falso positivo / UPnP**: A regra `1000100` marcou o tráfego local para `239.255.255.250:1900`. Ao incluir o `224.0.0.0/4` no `HOME_NET`, pare de alertar o legítimo multicast.

### Verificar

- **Snort 2.9.20 em produção (2026-12-18)**: `snort -T` OK com**55 regras**; `SnortIDS` `Running` e reportado tiroteio real de `1000090` (força bruta SSH em Loopback), `1000101` (porto 4444), `1000105` (cacho de agente do utilizador) e `1000110` (download) `.exe`); SSDP local não gera mais alertas `1000100`; `verify_snort.ps1`**28 / 28 OK** e gerente diretamente testado (opções 1-4, 10-12) e com menu interativo.

## [2.2.6] - 2026-12-18

### Corrigido

- Monitorização do Snort **com as regras do Rev 3 (`verify_snort.ps1`)**: O teste HTTP envia uma solicitação com `Host: wpad` para ativar o `1000071` SID (`content:"wpad"; http_header`), verifica o `1000072` SID (`/wpad.dat` em `http_uri`) e move o teste RDP (`1000040`) para Loopback contra `$LOCAL_IP:3389`, que é o destino real da regra. Antes, o RDP foi testado contra o gateway e WPAD com `Host: facebook.com`, então ambas as verificações deram AVSO enquanto as regras funcionavam.
- **Regras locais unificadas (`config/local.rules`, `extras/snort/local.rules`)**: ambas as cópias têm as mesmas 32 regras rev3 no ASCII e usam `$GATEWAY_IP` em DNS (`1000050` / `1000051`) regras de escape em vez de um IP fixo. `scripts/setup-snort.ps1` e `scripts/instalar-snort-opcional.ps1` instalam o mesmo conjunto.

### Verificar

- **Snort 2.9.20 produção (2026-12-18)**: `SnortIDS` (`Automatic`, `Running`), `snort.exe` ativado, `alert.ids` crescendo, `Snort_Health`, `Snort_LogRotate` e `Snort_Notify_Watcher` tarefas corretas, `integrity-check.ps1 -Verify` OK (49 arquivos) e `verify_snort.ps1`**28 / 28 OK**. As permissões herdadas do `C:\Snort\snort-notify.ps1` foram restauradas (apenas o `SERVICIO LOCAL` autorizado e o teste manual barrado).

## [2.2.5] - 2026-12-18

### Corrigido

- **Failsafe DNS com sonda de resolução real (`scripts/failsafe-dns.ps1`)**: além de verificar se o AdGuard Home abre a porta 53 (TCP), faz uma consulta DNS real (UDP 53 para `127.0.0.1`) de nomes conhecidos. Se o AdGuard responder, mas não resolver (DoH / Tor bridge), mude para o modo de emergência  (DNS público `1.1.1.1` / `1.0.0.1` e regras anti-leaking) para evitar deixar o equipamento sem a Internet. mais uma vez, restaure apenas o modo fortaleza (`127.0.0.1` + regras). Antes, uma queda de Tor com AdGuard vivo deixou o DNS sem resposta e o computador sem Internet sem emergência ativada.
- **Reiniciation of Tor by Failed Output (`scripts/watchdog.ps1`)**: se uma auditoria de ponta a ponta detectar a saída de Tor em 2 auditorias consecutivas (embora a porta SOCKS5 9050 permaneça aberta), reinicie o serviço `tor` com uma espera de 5 minutos entre o reinício. Uma vez que foi reiniciado apenas se a porta 9050 foi fechada.

### Verificar

- **Equipamento real (2026-12-18)**: `scripts/test_fortress.ps1` Suite da**28 / 28**. Os scripts redeployed que seguiram versões anteriores (`install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1`, `integrity-check.ps1`) foram atualizados, o SHA-256 com `integrity-check.ps1 -Create` (49 arquivos) foi regenerado e `data\adguard-home.sha256` foi atualizado para o binário assinado AdGuard Home v1.0.2. DNS, HTTPS, Tor, DoH bridge e watchdog testados em operação.

## [2.2.4] - 2026-12-14

### Adicionado

- **Instalação de um passo (`INSTALAR-TODO.cmd`)**: para iniciantes. Baixar
AdGuard Home, Tor e GoodbyeDPI das suas páginas oficiais, completas
Assistente do AdGuard Home por API (sem navegador), aplicar fortaleza,
instalar os serviços e verificar o resultado. Snort é opcional e
Pergunta no fim.
- **`scripts/descargar-componentes.ps1`**: baixar e descomprimir AdGuard Home,
Tor Expert Bundle e GoodbyeDPI. O Unpowerful suporta o `-SoloLista`.
- **`scripts/asistente-adguard.ps1`**: cria o usuário e senha do painel
com `/control/install/configure` e mantém as credenciais em
`C:\AdGuardHome\PANEL-CREDENCIALES.txt`.
- **`scripts/instalar-todo.ps1`**: executar todos os 8 passos e escrever
`instalar-todo.log`.
- **`scripts/instalar-snort-opcional.ps1`**e**`extras\snort\`**: integrar
Snort só se já estiver instalado. Se faltar, mostram o guia e não falham.
- **`LEEME-PRIMERO.txt`**: 4 passo breve dentro pacote.

### Alterado

- As traduções pendentes de `SECURITY`, `CONTRIBUTING`, `docs/ROADMAP`,
`docs/THREAT-MODEL` e `docs/LINUX` em 10 idiomas são incorporados ao repositório.

### Segurança

- A senha do Painel **já não está escrita nos registos de instalação**
(`instalar-todo.log`). Apenas permanece em `PANEL-CREDENCIALES.txt` e em
`config\.env`.

## [2.2.3] - 2026-12-14

### Adicionado

-  **Integração nativa de Snort 2.9.x Win64 IDS no Windows 11 (`config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Aposentadoria em modo IDS passivo no adaptador físico da LAN via Npcap (`LoopbackSupport=1`, `checksum_mode: none`), coexistindo com `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`) e `tor` (`127.0.0.1:9050`).
  - 27 regras locais (`SID 1000001` – `1000081`) para domínios monitorados, CMI em LAN, scanners Nmap (SYN / FIN / XMas / NULL / Payload), SSH (`:22`), RDP (`:3389`), DNS / DoT fora de AdGuard / Tor, descoberta local (mDNS / LLMNR / NBT-NS) e ataques WPAD.
  - `SnortIDS` serviço persistente com NSSM, monitoramento e auto-recuperação em `scripts/watchdog.ps1`, rotação automática de log (`snort-logrotate.ps1`), voucher de 1 clique (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) e reversão limpa (`revert_snort.ps1`).
  - Notificações de push com DPAPI (`LocalMachine`) e alto tópico de entropia `ntfy` através de Tor SOCKS5 (`snort-notify.ps1`) com *taxa limite* (20 s / 60 s por SID e raffle top) e higienização interna IPv4 / IPv6 IQ.

## [2.2.2] - 2026-12-02

### Adicionado

- **Bootstrap AdGuard Home `v1.0.0` verificado por SHA-256 (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**: Baixe ou atualize automaticamente `AdGuardHome.exe` para `v1.0.0` validando seu hash oficial SHA-256, faça backup / rollback e verifique `--check-config` sem tocar `AdGuardHome.yaml`, `.env` e `data/`.

### Alterado

- **Docker actualizado para AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: atualiza o rótulo `adguard/adguardhome:v0.107.80` para `adguard/adguardhome:v1.0.0` e imagem local `fortress-tor:2.2.2`.

### Corrigido

- **False`AVISO` na verificação de 14 `AdGuardHome_Fortress_Failsafe` (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: Grave `-AtStartup` com 3650 dias `-RepetitionDuration`, execute `AdGuardHome_Fortress_Failsafe` após instalar para validar a primeira execução como `SYSTEM`, e gerencie `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) no check 14 mostrando o código hexadecimal se houve um mau funcionamento.

## [2.2.1] - 2026-12-01

### Corrigido

-  **Firewall com perfil `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)**: corrige o bloco de saída `53/UDP+TCP` sobre `unbound.exe` enquanto ativa ou verifica o perfil recursivo `privacy`, ajustando as regras por perfil (`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` e `--unbound-uid` em `nftables`).
- **Anti-DoH políticas e privacidade para Brave (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: Expandir `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` e `WebRtcIPHandlingPolicy` para Bravo (`HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`).
-  **Preenchimento de modelos AdGuard Home e Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)**: desactivado `hostsfile_enabled` e `handle_ddr`, `statistics.interval` a `24h` e acrescenta anti-negação (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` e `harden-short-bufsize: yes` em Unbound.
- **Tor `torrc`, conforme especificado (`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (Proposta 236), `MaxCircuitDirtiness 600` (10 min com `IsolateSOCKSAuth`) e retirada do `CircuitBuildTimeout 10` ignorada pelo `LearnCircuitBuildTimeout`.
- **Sentinel AI com TTL (`scripts/ai_dns_guard.js`) transparente e de quarentena**: `data/checked_domains.json` armazena somente poços `hmac:` com sal e TTL 24 h (migrando arquivos herdados) e `blockDomain()` gerencia quarentena selada com expiração (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **Auditor da Lista Externa (`scripts/audit-filter-lists.ps1`)**: caches de filtro inspecionados em `data/filters` para detectar injeções de `$dnsrewrite` ou exceções inesperadas de `@@`.
- **Seer CSPRNG (`scripts/decoy_dns.js`)**: substituiu `Math.random()` por `crypto.randomInt` por distribuição triangular ligada ao jitter.
- **sem risco `PATH` lançador sequestrador (`launchers/*.cmd`, `launchers/*.vbs`)**: remove o recuo inseguro para `node` na `PATH` e procura apenas rotas de confiança absoluta (fechadas de forma justa).
- **Docker tipping (`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**: Acrescenta `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, `adguard/adguardhome:v0.107.80` e `fortress-tor:2.2.1`.
-  **Coerência documental e terminações de linha (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: `.gitattributes` para deterministas LF / CRLF, `SECURITY.md` totalmente em espanhol, documentação honesta de `privacy` (root traffic) `53/UDP` e `Quad9 + Cloudflare` (configurado por `DOH_UPSTREAMS`) e sincronização do Wiki do GitHub, eliminando a mutação `ServiceDll`.

### Alterado

-  **Novo Roteiro Unificado para `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)**: substitui e remove antigos `docs/ROADMAP*.md` e `docs/ROADMAP-3.0.0*.md`, reforço de todas as etapas e critérios de saída (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### Adicionado

- **Privacidade avançada da ponte DoH / Tor (`scripts/doh-tor-bridge.js`)**:
Aposentadoria do Cabeçalho de Identificação `User-Agent`, adicionado *EDNS0 pavimentação*
(RFC 8467 a 128 bytes com `--padding-block`) para atenuar
Análise de tamanho do pacote TLS / HTTP2 e rotação regular de credenciais
SOCKS5 RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`, 10 min).
- * * Autenticação obrigatória em `ControlPort 9051` (`config/torrc.template`,
`scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
`scripts/watchdog.ps1`) *: `CookieAuthentication 1` por padrão e helper
Partilha `Get-FortressTorAuthCommand` (senha ou cookie hexadecimal) com
migração poderosa através do `-EnsureControl`.
- * * Bypass LoQ e DoH (`scripts/install_fortress.ps1`,
`scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
`scripts/linux/nftables-fortress.sh`) *: adiciona bloco claro de
DNS-over-QUIC (`853/UDP`) e porta `443` TCP / UDP diretamente para resolução DoH
Informações públicas sobre o Windows Firewall e `nftables`.
- * * DPAPI figura de segredos em `config/.env` (`scripts/protect-env-secrets.ps1`,
`scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js`) *: figura em repouso
chaves sensíveis (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, fichas de alerta e
`TOR_CONTROL_PASSWORD`) com `DPAPI:<base64>` (`LocalMachine`), decifrável para
voo por PowerShell e Node.js.
- **chamada de Rye AI para Gemini por Tor (`scripts/ai_dns_guard.js`)**:
`AI_USE_TOR=1` por omissão no `generativelanguage.googleapis.com:443` para
SOCKS5 `127.0.0.1:9050` no modo *fechado por falha* (sem vazamento direto para limpar).
- **Verificação Authenticode em binários (`scripts/integrity-check.ps1`)**:
O manifesto SHA-256 monitora atualmente `AdGuardHome.exe`, `node.exe`,
`unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` e `tor.exe`
Estado e impressão digital da assinatura Authenticode.
- * * Segurança da cadeia de abastecimento no GitHub (`.github/workflows/*.yml`,
`tools/check-mermaid.js`) *: todos os GitHub Actions definidos por commit SHA
imutável, SLSA Provenance criptographic atstation in releases
(`actions/attest-build-provenance`), análise estática **CodeQL** em vez de
Sereia Valtifier JavaScript e Auto Diagrama em IC.
- **Suite aumentada para 28 verificações (`scripts/test_fortress.ps1`)**: adiciona
verificar 28 (regras `ControlPort` autenticadas + regras `DOQ_853` / `DOH_IPs`).

## [2.1.0] - 2026-12-01

### Adicionado

- **documentação bilíngue completa**: espelho (`*.en.md`) de
documentação com o seletor `[English](X.en.md) · [Español](X.md)` enquanto mantém
Espanhol como língua principal.
- **Puente Tor assistido (`scripts/tor-bridges.ps1`)**: detecta bloqueio de tor
leitura `status/bootstrap-phase` por `ControlPort 9051` (migração impotente
com `-EnsureControl`) ou avaria persistente (`firstFailureAt`), e
aplicação de `snowflake` ou `obfs4` após `tor.exe --verify-config`, cópias
`.bak-bridges-*` e reversão com `-Undo`.
- **Upstream Aposentadoria (`scripts/rotate-upstream.ps1`)** verificado: Ensaio
Resolução e DNSSEC (bit `AD`) em `5336` / `5350` / `5335` (`UPSTREAM_CANDIDATES`)
na `.env` na `privacy` restrita à `5335`). opt-in (`UPSTREAM_ROTATION=1`),
tarefa diária `AdGuardHome_Fortress_UpstreamRotate` (04: 00, SISTEMA),
Invariantes YAML rigorosos, `--check-config` e rollback automático.
- * * opt-in (`scripts/fortress-alerts.ps1`,
`scripts/fortress-health.ps1`) *: `ntfy` (`https://` ou
`http://127.0.0.1` / `localhost`) e Telegram (TLS 1.2 +) à medida que o gasoduto cai,
Tor circuito quebrado ou Failsafe entra em emergência. Basta enviar equipamento, nível,
código, definir mensagem e hora UTC (nunca consultas) com limite de taxa
`ALERT_MIN_INTERVAL`.
- Regras anti- fuga do **Linux (`scripts/linux/nftables-fortress.sh`)**: Quadro
`inet fortress` isolado por Tor Numérica UID (`id -u` ou `--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` e `--status`.
- **Suite aumentada para 27 verificações (`scripts/test_fortress.ps1`)**: adiciona
24-27 verificações (`privacy` sem terceiros, alertas opt-in sem perguntas, saída / pontes
Tor e rotação sem deriva).
- * * Controlos preventivos na CI (`tools/check-ps-param-collisions.ps1`,
`.github/workflows/main.yml`) *: Detecção AST de colisões de parâmetros
`[switch]`, `$scriptsToCopy`, `bash -n` / `shellcheck`
em scripts Linux e consistência de versão (`package.json` / `CHANGELOG` / `README`).

### Corrigido

- Integração completa de `2.1.0` em sistemas de estabilidade `2.0.7`
(DoH / HTTP2 bridge, A sentinela, Decoy, analisador, médico, geradores YAML)
e Docker) mais correção `Get-FortressEnvValue` em chaves `.env` vazias,
Colisão `$check` em `tor-bridges.ps1` e escrita de passagem simples
`rotate-upstream.ps1`.

## [2.0.7] - 2026-12-01

### Corrigido

- Multiplexação **e estabilidade da ponte HTTP / 2 em `scripts/doh-tor-bridge.js`**:
Reusa as sessões `ClientHttp2Session` ativadas pela resolução com
Apertos de mão simultâneos (`connectingPromise`), neutraliza rejeições tardias em
fundo após `withCallerTimeout` para evitar a queda
`unhandledRejection`, normaliza ID de transação DNS nas respostas DoH
cackled (RFC 8484), suporta pipeling TCP sem fechar o soquete antes de um
`SERVFAIL` individual e escreve `doh-bridge-status.json` com encosto seguro
antes de blocos de arquivos no Windows.
- **Proteção de rede, modelo e painel em `scripts/ai_dns_guard.js`**:
Carregando `.env` antes de transferir `AGH_PORT` (`3000` por padrão), use o cabeçalho
`x-goog-api-key`, sempre aplicar `heuristicVerdict` a erros ou timeouts de
rede para Gemini (fechando o bypass `'SAFE'`), mude automaticamente para
modelo (`gemini-2.5-flash-lite` <-> `gemini-3.5-flash-lite`) se
API retorna `HTTP 404`, pausa digitalização 31 minutos para `HTTP 401/403/429` e
Reducia as marcas de tempo da `querylog` para evitar falsos C2 positivos.
- **Anti-cascata e proteção de loop em `scripts/decoy_dns.js`**: limites
resolução interna para `tries: 1`, mantém o loop ativo com disjuntor
de 5 minutos como AdGuard / Tor são lentos, correções `BASE_DIR` implantado e
protege a escrita atômica do `decoy-status.json` no Windows.
- **`.cmd` e `.vbs` (`launchers/*`)** Jarro: corrige a sobreposição de
`FORTRESS_DIR` no modo repositório, normaliza terminações de linha CRLF e unifica
A delegação VBScript em `.cmd` com `node\node.exe` portátil sob `SYSTEM`.
- * * Cache desempregada e cura automática falso positivo no `scripts/watchdog.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/fortress-health.ps1` e `scripts/failsafe-dns.ps1` *:
remove `Clear-DnsClientCache` incondicional a cada 60 / 120 s se não houvesse
Reparações, `5350` com `.onion` como ponte `5336` é ativada
(prevenir a falsa degradação e preservar o `5336` excepto o `-AllowUpstreamFallback`),
Expandir timeouts sobre Tor para 12 s com verificação de saída em `443` se um
o nó rejeita o `80` e espera uma paragem eficaz do `AdGuardHome` antes
Escreva `AdGuardHome.yaml`.
- * * Coerência com ACLs, guardião e instalador (`protect-fortress.ps1`,
`watchdog-guard.ps1`, `install_fortress.ps1`, `integrity-check.ps1`,
`repair-system.ps1`, `uninstall_fortress.ps1`) *: atualizar o manifesto
como já existe embora `-SkipProtection` (evitando reversões de
), continua lendo S4U em `data` / `logs`, cria regras de bloqueio
`443` diretamente para `AdGuardHome.exe`, remove tarefas duplas e apenas herdadas
inicia `unbound` no perfil `privacy`.
- * * Diagnóstico positivo falso (`scripts/fortress-doctor.ps1`,
`scripts/fortress-health.ps1`) *: `Get-FortressProcessList` retorna sempre
um array (no PowerShell 5.1 um único processo não foi atualizado e o `.Count`
Valor `$null`), e o médico só analisa os últimos 15 minutos de log
(e desde o início da ponte atual) em vez de erros do dia anterior.
- * * Recarregando o novo código (`install_fortress.ps1`,
`protect-fortress.ps1`) *: parar a ponte antes do relançamento
(`-MultipleInstances IgnoreNew` ignorou a inicialização), recita cão de observação,
sentinela e isca e corrigir elementos raiz com ACL vazio.
- Modelo **Gemini por padrão**: `gemini-3.5-flash-lite` (com encosto)
automático para `gemini-2.5-flash-lite` antes de `HTTP 404`).
- **Docker Profile e geradores YAML (`docker/*`, `tools/*.js`)**: adiciona
`healthcheck` no sidecar `doh-bridge` antes de iniciar `adguardhome`, reparações
o nível superior YAML seção particionamento em `tools/generate_config.js`
e `tools/build_master_fortress.js` (sem chaves duplas) e previne
`tools/apply_*.js` e `tools/update_adguard_settings.js`
público rio acima fora de Tor.

## [2.0.6] - 2026-11-30

### Eliminado

- **Canal de Correio Privado**: `scripts/alert-email.ps1`,
SMTP e `.eml` geração. O e-mail é um assunto separado
Servidor de DNS O analisador deixa os alertas em
`data/analyzer-events.jsonl` e `analyzer.log`.

### Alterado

- **Analyzer (`scripts/fortress-analyzer.ps1`)**: remove parâmetro
`-NoEmail` e todas as dependências do canal de e- mail. Reparações, status
e os eventos não mudam.
- **Versão do pacote:** `2.0.6`.

## [2.0.5] - 2026-11-30

### Adicionado

- **Analisador em tempo real (`scripts/fortress-analyzer.ps1`)**: cada
minutos com status JSON, eventos JSONL e log rotativo. Serviços de controlo,
DNS UDP / TCP, Tor Socks / DNSPort, adaptadores, regras anti-leaking, Heartbeat,
CPU, RAM, disco, IPv6 e conexões diretas do AdGuard. Serviços de reforma,
DNS, firewall e atualização; Reinicie o AdGuard após duas avarias frias.
- **Correio privado (`scripts/alert-email.ps1`)**: SMTP com TLS e senha
DPAPI, mensagem local `.eml` com ACL privado e configuração Git livre
`config/alert-email.json`. Sem SMTP / destinatário uma conta não é inventada:
O canal está pronto e a entrega disponível do `.eml` local.
- Documentação **(`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: funcionamento,
status, reparos, configuração SMTP, limites e modelo de privacidade.

### Alterado

- Ponte opcional **5336**: o cão de guarda, `fortress-health.ps1` e
check 23 só requer se `AdGuardHome.yaml` declarar como
A montante. O perfil atual (`127.0.0.1:5350`) não gera mais um erro
Nem a validação do AdGuard de uma ponte legada quebrada será bloqueada.
- Teste **`AdGuardHome_Fortress_Analyzer`**: registo a cada minuto na S4U,
escondido com uma instância única e um limite de cinco minutos. Está eliminado em...
Desinstalar.
- **Versão do pacote:** `2.0.5`.

### Corrigido

- **DNS IPv4 / IPv6 em todas as interfaces**: Failsafe, instalador e
`repair-system.ps1` corrigir `127.0.0.1` em todos os adaptadores não-loopback com
IP, incluindo WiFi, virtual e offline. Adicionar `::1` apenas se a pilha
O IPv6 foi ativado; com `DisabledComponents=255` você não toca em IPv6 e existem
É um protocolo. IPv6 `fec0:...` DNS que permaneceram em
Interfaces ocultas.
- Teste **Estendido** 17: demanda IPv4 `127.0.0.1`, IPv6 `::1`, ouça
AdGuard na `::1:53` e uma consulta real pelo IPv6. permanece um conjunto de
23 cheques.

### Documentação

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: intervalo, comandos
verificação, limites e renovação de DNS por interface.
- Readme e problemas de atualização para Wi-Fi e IPv6.

## [2.0.4] - 2026-11-28

Monitoramento abrangente do forte no Windows 11 e correção de falhas
Isso impediu o 23 / 23.

### Adicionado

- **Verificação documentada (`docs/VERIFICACION-2026-11-28.md`)**: linha de base
20 / 23, causas de raiz, mudanças, evidência final 23 / 23 e limites conhecidos.
- **DNS som robusto com** Suite: Ensaio 4, 5, 6 e 18 de utilização
`Test-FortressDnsQuery` com tempo limite explícito, porta e RCODE, em vez de
`Resolve-DnsName -QuickTimeout` / `nslookup -port`.
- **Reparação Consolidada (`repair-system.ps1`)**: ACL, regras de entrada
3000 / 9050, tarefas S4U, endurecimento, um DNS ativo e variedade.
- **DHCP diagnóstico (`test-dhcp-mode.ps1`)**: DHCP com as regras
Desactivado temporariamente e sempre restaurar `127.0.0.1`.
- Teste **Harden**: Teste 1 / 3 ligações rejeitadas fora do teste de loopback 2
o teste `IsTor` 14 requer um teste de falha ativa 16 avisa se
Teste de Hash faltando 19 avisa se cão de observação / guardião estão desativados Teste
21 notificar se o `integrity-check.ps1` permanecer. A Suite Reforma Exlt 1 com
Todas as reformas da `repair-system.ps1` que tenham falhado / warn saem 1 se o DNS n.o
É isso.

### Alterado

- **Watchdog e** Guardian estão registrados com o usuário de hoje em S4U / Highest, e
como sistema, porque `permcheck` do AdGuard remove o sistema de ACL.
- **`repair-system.ps1`** só altera o sistema DNS com `-SetSystemDns`
Antes colocá-lo em `127.0.0.1` em cada corrida.
-  **cópias** do instalador `fortress-health.ps1`, `fortress-doctor.ps1`,
`dns-probe.js` e `set-adguard-upstreams.js`, e registrar o relógio com
Conta corrente.
- O teste **17** devolve o WRNA se o DNS for automático: É a activação.
final excepcional, não um fracasso da fortaleza.

### Corrigido

- **Heartbeat old (Teste 13)**: `watchdog.heartbeat` ACL e
ativo relógio cão coração fresco bater em 10-22 p.m.
- * * Acesso negado ao `fortress.manifest.json` e
`edition-hardening.report.json` (Teste 21) * *: Leitura do usuário ACL e
Novo manifesto (38 arquivos).
- **NetBIOS pendente (teste 22)**: `network-hardening.state.json` com escrita
para Administradores `harden-network-protocols.ps1` EXIT 0. Requer
Reiniciar para a eficácia total.

### Notas

- O DNS automático (DHCP) não resolve enquanto as regras são ativadas
`AdGuard_Block_Outbound_DNS_UDP/TCP` (Programa = Qualquer, RemotePort = 53) status
funcional é `127.0.0.1` e `AdGuardHome_DNS_Failsafe` mantém-no. Não ser
Desactivar sem um plano alternativo.
- O teste controlado de DHCP confirmou que o roteador `192.168.0.1` rejeita
DNS mesmo com um status de usuário de firewall aberto aprovado
`127.0.0.1` final.
- **Versão do pacote:** `2.0.4`.
- Suíte Final: **23 / 23**. Publicado no ramo `main` de
`github.com/jpscalero/adguardhome-tor-dns-fortress` com
2.0.4. Nenhuma tag foi criada ou liberada automaticamente.

## [2.0.3] - 2026-11-26

Placa de segurança: fechar a descoberta de nomes e SMBv1, as avenidas
Classes de envenenamento e liberação de credenciais nas redes locais.

### Adicionado

- * * Carregando protocolos locais
(`scripts/harden-network-protocols.ps1`) * *: LLMNR desabilitado
(`EnableMulticast=0`), TCP / IP NetBIOS para todos os adaptadores
(`NetbiosOptions=2`), WPAD (`AutoDetect=0` e `DisableWpad=1`) e SMBv1
(servidor e cliente `mrxsmb10`). Gravar o estado original em
`network-hardening.state.json` e revendido com amostra `-Undo` `-DryRun`
O estado sem tocar em nada.
- Instalação inicial do **(`docs/INSTALACION-FACIL.md`)**: passo um guia
passo para aqueles que nunca usaram GitHub, PowerShell e Tor com links para
Baixe, os avisos do SmartScreen e a solução básica de problemas.
- **Com duplo clique em (`INSTALAR.cmd`)**: levanta-se sozinho, prepara o
usuário criado no assistente do AdGuard Home, gera `config\.env`,
Baixe o nó portátil se faltar, aplique a configuração e inicie o
serviços. Inclui `COMPROBAR.cmd` e `DESINSTALAR.cmd` para cuidados diários.
- **Suite 22 verifique**: Verifica LLMNR, WPAD NetBIOS e SMBv1.
- Ponte **DoH-Over-Tor (`scripts/doh-tor-bridge.js`)**: Ouvir DNS em
`127.0.0.1:5336` (UDP / TCP) e enviá-lo para Quad9 por DoH através
`127.0.0.1:9050`, validando TLS e enviando o bit DO.
AdGuard Home não abre mais DNS diretamente para a Internet.
- Teste **Suite 23**: verifica a ponte e seus ouvintes e que
O AdGuard não tem conexões diretas estabelecidas em 53/443/853.

### Alterado

- **instalador:** novo modificador `-SkipNetworkHardening` Endurecimento
A rede é aplicada após a privacidade do navegador. O perfil DNS por
defeito passa para `tor` e registra tarefa `AdGuardHome_Fortress_DoHBridge`
com repetição a cada 5 minutos. `-SkipUnbound` atualmente omite apenas Unbound, não a
Perfil do DNS.
- **Desinstalador:** revere aperto de rede e apagar seu status com
`-RemoveData`.
- **Test Suite**: de 21 a 23 controlos (22 rede local, 23
DoH / Ponte Tor e fugas directas).
- **Versão do pacote:** `2.0.3`.

### Corrigido

- **Fanga DNS por `http_proxy`**: AdGuard Home apenas aplicando `http_proxy` à sua
Cliente HTTP. `dnsproxy` não suporta `socks5://` a montante, portanto
DoH foi direto para Quad9 / Cloudfrare. Agora o `tor`, `speed` e
`censorship` alvo ponte local `127.0.0.1:5336` A ponte é o único
Ele está a falar com o `127.0.0.1:9050`. Sem retrocesso directo: se a ponte cair,
O DNS está fechado. O DNSSEC permanece válido em Quad9 e `.onion` em 5350.
- **Bug `Resolve-DnsName -Port`**: PowerShell 5.1 não tem esse parâmetro. A
Verificações Unbound (`setup-unbound.ps1`) e Suite agora usam
`nslookup -port=...`, que também distingue a resposta real do servidor.

### Notas de migração

- A primeira execução sobre um `AdGuardHome.yaml` anterior migra o bloco
DNS: mantém filtros, usuários e outras chaves, cria backup e válido com
`--check-config`. Se a ponte não ouvir às 5336, o perfil não se aplica.
- NetBIOS e SMBv1 podem exigir reinício para completar a alteração.
Desativando SMBv1 quebra equipamentos muito antigos (Windows XP / 2003 e algum NAS):
usar `harden-network-protocols.ps1 -Undo` para voltar.

## [2.0.2] - 2026-11-25

Fechamento da dívida operacional de 2.0.1 e salto da fase 5: a fortaleza e
Não depende de um resolvedor de terceiros e resiste melhor à manipulação local.

### Adicionado

- * * Solução repetitiva em si (`config/unbound.conf.template`,
`scripts/setup-unbound.ps1`) *: Unbound só ouve em `127.0.0.1:5335`,
resolve a partir da raiz, válido DNSSEC com âncora de confiança RFC 5011 e
escrever o registo de consultas. O instalador verifica o SHA256 do ZIP oficial e
Serviço de registo ou tarefa; O Sr. O `-Undo` retirou-se.
- **DNS Profiles (`scripts/apply-dns-profile.ps1`)**: `privacy` (recursivo)
), `speed` (DoH) e `censorship` (DoH com tempo limite
para redes hostis). Reescrever apenas o bloco `FORTRESS-UPSTREAM`,
criar backup, válido com `--check-config` e revere se você falhar. Novo
`DNS_PROFILE` em `config/.env`.
- **Capa antimanuseio (`scripts/protect-fortress.ps1`)**: ACL Solo
leitura do usuário em scripts / jarro e acesso exclusivo a
SISTEMA / Administradores da recuperação automática `config`, `data` e `logs` de
AdGuardHome, tor, GoodbyeDPI e cão de guarda não ligado com repetição a cada 5 minutos;
Regras de firewall de entrada para 3000, 9050, 9051, 5350 e 5335.
- **Guardião do cão de guarda (`scripts/watchdog-guard.ps1`)**: a cada 10 minutos
Verifique Heartbeat, recite a tarefa de observar cão se ele desaparece, começa
serviços, reativa regras anti-escape e restaura scripts alterados.
- **SHA256 (`scripts/integrity-check.ps1`)** integridade: cópias múltiplas e de base
a partir de Scripts e `-Create` binário, `-Verify` e `-Restore`. A suite falha se um
Isso é uma mudança.
- Privacidade do navegador **(`scripts/harden-browser-privacy.ps1`)**: Firefox
com `privacy.resistFingerprinting` (fuso horário UTC, idioma em -US),
isolamento de cookies e WERTC desativados; Chrome / Edge sem cookies de
e com DoH Expandir. Reversível com `-Undo`.
- Suíte **com 21 verificações**: perfil recursivo, tarefas reforçadas, LCA e
Recuperação de serviços, integridade e regras.
- Pacote **CI**: trabalho que compara `git archive` com `git ls-files` de modo que
um ZIP incompleto nunca mais será publicado.

### Alterado

- **Liberação (`release.yml`)**: `workflow_dispatch` requer uma etiqueta `vX.Y.Z`
um existente, faz check out exato, rejeita branches, calcula o título
`# Fortaleza DNS <tag>` e verifica o conteúdo ZIP antes de publicar.
- **instalador:** novo `-Profile`, `-SkipUnbound` modificadores,
`-SkipProtection` e `-SkipBrowserPrivacy` O cão de guarda está registado com
Aposentadoria e o guardião vai com a exibição.
- **Desinstalador:** Revere proteção, privacidade do navegador e Unbound, e
remove novas regras de entrada.
- **Versão do pacote:** `2.0.2`.

### Corrigido

- **Dívida de libertação 2.0.1**: a libertação manual já não pode embalar
Ramo `main` ou para herdar o título da versão anterior
de `docs/RELEASE-NOTES.md` com tag real.

### Notas de migração

- Nada foi posto para fora. O perfil padrão permanece `speed` e
Aposentadoria: `scripts\setup-unbound.ps1 -PackagePath <zip>` e após
`scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- A versão `v2.0.0` deve ser excluída manualmente no GitHub (`gh release delete v2.0.0`).
As licenças de repositório são necessárias e não são automatizadas a partir do fluxo de trabalho.


- **Preparação de Credenciais (`scripts/preparar-config-inicial.ps1`)**: Toma.
o hash bcrypt que cria e injeta o assistente do AdGuard Home
Endureça o modelo sem pedir ao usuário para editar YAML ou gerar hashes.
- **Serviços automáticos (`scripts/instalar-servicios.ps1`)**: e
Iniciar AdGuard Home, Tor e, se disponível, GoodbyeDPI. Se GoodbyeDPI
Isso é mau.
- **Windows Edit Profiles (`scripts/windows-edition.ps1`)**: detecta
Home, Pro, Pro for Workstations, Pro Education, Education, Enterprise, LTSC,
IoT e Server atribuem uma camada e decidem quais módulos de endurecimento são aplicados.
- **Endurecimento por emissão (`scripts/apply-edition-hardening.ps1`)**: aplicar
Registro Firewall, registro de clientes DNS e auditoria da Defender (ASR / NP / CFA)
em Pro ou mais Verifique AppLocker, Controle de App, Guarda Criativa,
BitLocker, Hyper-V / Sandbox e Application Guard sem habilitá-los; gera
`edition-hardening.report.json` e mantém o estado reversível em
`edition-hardening.state.json`. Admita `-DryRun`, `-Undo` e `-Edition`.
- Documentação da emissão de **(`docs/EDICIONES-WINDOWS.md`)**: matriz completa
pela edição, explicação da Ethernet e casos especiais (somente IPv6, portais)
Cativantes, VPN, adaptadores virtuais).

### Alterado

- **`install_fortress.ps1`**: novos `-EditionProfile` e
`-SkipEditionHardening` O instalador mostra o perfil encontrado, copia
Editar scripts e aplicar o endurecimento correspondente após DoH de
navegadores.
- **`install_fortress.ps1`**: novo modificador `-SkipDiagnostics` para
verificação final de execução do instalador fácil após o início
serviços, em vez de antes.
- **Sonda Suite (`scripts/test_fortress.ps1`)**: mostra como
Windows e edição resumo endurecimento sem alterar as verificações
existente adiciona check 17, que verifica que o DNS IPv4 real
Windows aponta para `127.0.0.1` em adaptadores físicos ativos.
- **Desinstaller (`scripts/uninstall_fortress.ps1`)**: reverenciar o endurecimento da
edição com `apply-edition-hardening.ps1 -Undo` antes de apagar dados.

### Corrigido

- **Module Fage forçando um perfil de edição**: `-Edition Enterprise` em
Uma equipe Pro ativou o relatório Enterprise e em casa poderia ativar o
registro de firewall, cliente DNS e esse mesmo relatório, porque aqueles
módulos declarados `Available = $true` e apenas olhou para o nível solicitado.
Agora a edição atual sempre corta o perfil solicitado (`Tier` nunca ultrapassa
`DetectedTier`) e cada módulo também verifica o nível encontrado, então um
Home Team não dirige nada Pro, Pro nada sobre Educação e nenhum deles
Dois relatórios da Enterprise. O perfil forçado acima da edição
mostra como `(forzado, limitado a …)` com um aviso visível.
- **Acentos e símbolos corrompidos na consola**: Windows PowerShell 5.1
Ele escreveu com a página de código do OEM e a Suite mostrou `T?nel`,
`Resoluci?n` e `???` no cabeçalho. O novo ajudante
`scripts/console-utf8.ps1` corrige a saída UTF-8 do processo e carregado de
todos os scripts, assim `COMPROBAR.cmd` e execuções diretas agora
exibir acentos e escudo corretamente sem tocar na configuração de
sistema.
- **Controlo de gestão em `.cmd`**: `fltmc filters` é utilizado com
lugar de `net session`, que não é confiável no Windows Home.
- **BOM UTF-8 em scripts PowerShell**: adicionou o cabeçalho ao cinco
Os scripts que não os tinham e o CI agora os verifica em cada execução.
- **DoH (`harden-browser-doh.ps1`)**: o `policies.json` está escrito
sem BOM, são preservadas cópias `.fortress-bak` antes de serem alteradas e `-Undo`
restaurar essa cópia ou remover apenas `DNSOverHTTPS` sem excluir outras políticas.
- **Services (`instalar-servicios.ps1`)**: AdGuard Home instala a partir da sua
pasta própria e script já não falha se Tor, AdGuard ou GoodbyeDPI foram
e pode ser repetido com certeza.
- **Documentação:** A saída do modelo de Readme reflete 16
controlos reais, a descrição dos resolvedores coincide com
modelo e aviso da isca são documentados como `AVISO`, e não como `FAILED`.

## [2.0.1] - 2026-11-24

### Corrigido

- **Pacote de lançamento incompleto**: O fluxo de trabalho copiou pastas com um
lista manual e ZIP 2.0.0 saiu sem `docker/` e `.github/`
(50 entradas de 62). Agora usamos `git archive`, que exatamente coloca o
arquivos versados e não pode ser esquecido nada.

## [2.0.0] - 2026-11-24

Consolidação da produção e melhoria das correções de produção e produção
privacidade excepcional. Nada é suprimido: A coisa toda de 1.0.0 ainda funciona.

### Adicionado

- **Failsecure Network (`scripts/failsafe-dns.ps1`)**: verificar a cada dois minutos
com sonda TCP para a porta 53. Restabelece as regras `127.0.0.1` e anti- fuga se
AdGuard respondeu e mudou-se para emergência (DNS público e regras fora) caso contrário.
Nunca pise em um DNS alienígena para a fortaleza e apoie `-DryRun`, `-Trace` e `-Restore`.
- **Reforma dos segredos (`scripts/harden-env-acl.ps1`)**: remove a herança
de `config/.env`, deixe apenas SISTEMA, Administradores e o proprietário, e salve
O ACL original com `-Restore`.
- **Node portátil verificado (`scripts/bootstrap-node-portable.ps1`)**: baixar
o ZIP oficial, verifica SHA256 versus `SHASUMS256.txt` e deixa-o em
`<fortress>\node` sem tocar no registo (preveni o erro 1603 do MSI).
- **lançador Robuster**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
`ocultar_guardia.vbs` e `ocultar_decoy.vbs` resolvem rotas e `node.exe`
portátil, também quando o cão de guarda os executa como SISTEMA.
- **DoH do navegador deficiente (`scripts/harden-browser-doh.ps1`)**: políticas
do Chrome, Edge e Firefox para que AdGuard Home com `-Undo` não saltem.
- **`AI_MODE` na sentinela**: `off`, `local` (Olama), `aggregate` (hash com
sal por padrão) e `full`. No `aggregate` o domínio nunca sai da equipe.
- **Expandir regras anti- fuga**: 853 / TCP (DoT) e 553 / UDP
(mDNS) assim como 53 / UDP e 53 / TCP.
- Suíte **com 16 verificações**: `.env` ACL, regras 853 / mDNS, frescura de
Heartbeat, Failsecure task, políticas DoH e integridade binária.
- **Desinstaller (`scripts/uninstall_fortress.ps1`)**: Desfazer trabalhos de casa, regras,
DNS, políticas e ACL com `-DryRun` e `-RemoveData` opcional.
- **unitário sem testes de rede (`tests/*.test.js`)**: entropia, ápice, sinalização,
caligrafia local e heurísticas com `node --test`.
- **CI real**: Fluxo de trabalho PowerShell (sintaxe + PSScriptAnalyzer), Nó
(sintaxe + testes), invariantes de configuração, gitleaks, actionlint e
Markdownlint. Lançamento automático por tag com `SHA256SUMS`.
- **Modelos:** problemas de bug e atualização, modelo PR, `CODEOWNERS`,
`dependabot.yml`, terceiros `NOTICE` e `docs/LIMITS.md`.
- **Perfil Docker / Linux** em `docker/` (AdGuard Home + Tor) e `docs/LINUX.md`.

### Alterado

- **Watchdog sem ciclos de relançamento**: verifica credenciais e `AI_MODE`
antes de iniciar o sentinela, detectar o lançador voador e aplicar
5 minutos de arrefecimento. Elimina fugas de processos `wscript` observados em
produção (188 processos).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, copiado
de novos scripts, registro de Failsecure e ACL de `.env` para
Fim da instalação.
- **`torrc.template`**: `IsolateSOCKSAuth` em `SocksPort` e `ClientUseIPv6 0`
para evitar pausas de circuito silencioso.
- **Suite**: de 10 a 16 verificações e cabeçalho atualizado.

### Corrigido

- **secreta leitura pulga**: O ACL herdado da `config/.env` incluiu
Recipiente de aplicação SID (`S-1-15-3-...`) e
Gemini e a senha do Painel para aplicativos embalados.
- **Sentinel sem credenciais**: não é mais relegado para um loop infinito notificar um
E espere cinco minutos.
- **`AI_MODE=aggregate` sem código**: cai para heurísticas locais em vez de
Falhou.

## [1.0.0] - 2026-09-30

### Adicionado
- **Tunnel Tor SOCKS5 by Upstream (`AdGuardHome.template.yaml`)**: Roteando rigorosamente todas as solicitações de DNS upstream para o proxy SOCKS5 local de Tor (`[https://...] socks5://127.0.0.1:9050`), garantindo que DoH resolve nunca observar o endereço IP real.
- **Suíte diagnóstica estendida para 10 testes (`scripts/test_fortress.ps1`)**: Monitoramento automatizado de portas 53 UDP, proxy SOCKS5 Tor (9050), DNS nativo Tor (5350), resolução local, mapeamento IP virtual `.onion`, dGA / bloco de telemetria, driver GoodbyeDPI, A sentinela, gerador de isca e status SharedAccess.
- **Batimentos cardíacos e resiliência no cão de guarda (`scripts/watchdog.ps1`)**: Loop central protegido de exceções não controladas com arquivo `watchdog.heartbeat` para auditoria de ciclos perdidos e suporte de rotação de circuito Tor (`SIGNAL NEWNYM` na porta 9051 via `TOR_CONTROL_PASSWORD`).
- **Verificação inicial e conjunto de bancos (`scripts/decoy_dns.js`)**: Monitoramento inicial da conectividade `127.0.0.1` com retrocesso exponencial e diversificação de tráfego com um pool misto (70% acadêmico / 30% de tráfego web popular) para mitigar a impressão digital.
- **Políticas de repositório**: Adenda `SECURITY.md` com um procedimento de divulgação responsável e `CONTRIBUTING.md` com padrões de codificação UTF-8 com BOM e TypeScript / JavaScript stdlib.
- **Documentação de reversibilidade**: Nova seção `docs/WINDOWS_PORT_53_FIX.md` que detalha os passos para restaurar a configuração original do Windows e o serviço `SharedAccess`.

### Alterado
- **Parâmetro portátil (`tools/*.js` e `launchers/*.vbs`)**: Substituição da `C:\AdGuardHome` Hardcoded Roads pela `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` e resolução dinâmica de estradas pela `FileSystemObject` em todos os lançadores silenciosos VBScript.
- **Tor Optimization (`config/torrc.template`)**: Configuração `MaxCircuitDirtiness 1800` (30 minutos para evitar churn de circuito excessivo), habilitação `ControlPort 127.0.0.1:9051`, instruções de criptografia `HashedControlPassword`, anticensura (`UseBridges`) e documentação de todas as diretivas.
- Método de embalagem **(`package.json`)**: Definição de `"engines": { "node": ">=18" }`, scripts de verificação, aviso de informação no `postinstall`, links para repositório, bugs e autopage.
- **Secure Port Arbitration 53 (`scripts/watchdog.ps1`)**: Lista branca de processos autorizados (`dnscache`, `svchost`, `wslhost`, `wslrelay` e `AdGuardHome`) para evitar terminações acidentais de serviços essenciais do sistema operacional.
- **Cliente HTTP roubado (`scripts/ai_dns_guard.js`)**: agentes HTTP / HTTPS dedicados (`keepAlive: false`, `maxSockets: 4`), destruição forçada de soquetes com conexão ou timeouts abortos e captura de `SIGINT` / `SIGTERM` sinalização para desligamento de ponta.

### Corrigido
- **UTF-8 Codificação com BOM em scripts PowerShell**: Conversão de `install_fortress.ps1`, `watchdog.ps1` e `test_fortress.ps1` para UTF-8 com formato BOM (`0xEF, 0xBB, 0xBF`), resolvendo o bloqueio de erro sintético no Windows PowerShell 5.1.
- **Eliminação da mutação destruidora da `ServiceDll`**: A modificação do `ServiceDll = ipnathlp.dll.disabled` ao instalador foi eliminada adotando uma solução clara baseada no `IcsDnsEnabled=0` e eliminação de tigres não classificados.
- **Processamento de `.env`**: Parser melhorado de expressões regulares de variáveis de ambiente para omitir comentários e limpar aspas em valores.
