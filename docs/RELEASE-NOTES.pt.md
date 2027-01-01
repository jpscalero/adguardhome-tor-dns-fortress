# DNS fortaleza - notas de versão

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Este arquivo alimenta o corpo da versão (`body_path` em
> `.github/workflows/release.yml`). **permanece sem o número da versão**: e
> fluxo de trabalho calcula `# Fortaleza DNS <tag>` e coloca-o mais cedo, então uma versão
> novo nunca herda o número do anterior.

Base `2.2.2` → `2.3.0` evoluída na **`3.0.0`** para uma plataforma unificada de **Privacidade DNS, Evasão Anticensura, IA/XDR 100% Local e NIDS Perimetral**: `INSTALAR-TODO.cmd` baixa AdGuard Home, Tor e GoodbyeDPI com SHA-256 + Authenticode, configura o painel via API sem expor senhas na CLI e integra Snort IDS (76 regras) e Fortress XDR Local v4.5.2.

## 3.0.0 — Fortaleza DNS + Fortress XDR Local v4.5.2 + Snort 76 regras + CI CodeQL v4

- **Fortress XDR Local v4.5.2 (`fortress-xdr/`):** motor XDR loopback (`127.0.0.1:18443`, Bearer 256-bit) com 4 modelos ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`), verificação SHA-256 fail-closed, 400 regras Sigma, YARA lazy (TTL 120 s), leitor **Sysmon nativo `wevtapi.dll`**, **JA4 em streaming (`tshark`)**, detector **DNS Bypass** (Sysmon 3 vs 22 + cache `Dnscache`), **Memscan RWX** HVCI, **Grafo Temporal** anti-FP e **LLM 8B sob demanda** (`Foundation-Sec-8B` + Advogado do Diabo) com limpeza de órfãos e **0 MiB VRAM em repouso**.
- **AI DNS Sentinel (`scripts/ai_dns_*.js`):** 18 sinais locais (`ai_dns_features.js`), baseline (`ai_dns_baseline.js`), allowlist (`ai_dns_feedback.js`), triagem (`ai-fortress-triage.ps1`) e ponte para o Fortress XDR com privacidade HMAC por padrão.
- **Snort IDS ampliado para 76 regras (`SID 1000001`–`1000133`):** +20 regras ASCII validadas com `snort -T` (DoH bypass TCP/UDP/SNI, DNS tunneling, vazamento `.onion`, C2 Cobalt Strike/Sliver/IRC, movimentação lateral WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI e rajadas NTP) com filtros `event_filter` em `threshold.append`.
- **Hardening ACL e resiliência:** purga de SIDs explícitos residuais (`S-1-5-21-...`) em `Grant-Acl` e `Set-FortressPathAcl`, Watchdog v3.1 escalonado e rotação reativa em `doh-tor-bridge.js`.
- **Qualidade, CI e documentação:** **174 testes** (`140` guard + `11` IA + `3` admin + `20` XDR pytest), CI 7/7 em Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, documentação renovada em 12 idiomas, Wiki v3.0.0 completa e **28 RFC Issues (`#6`–`#33`)** em 5 Milestones (`v3.1` → `v5.0`).

## 2.3.0 — auditoria integral 3–4k: release consolidada

- **Resumo**: a release 2.3.0 reúne as fases 3, 4 e 4b–4k da auditoria integral (mais de 12 commits) e publica as correções F-01..F-31: privacidade fail-closed, permissões por escopos, concorrência com bloqueios globais, Snort endurecido, DoH IPv6 no nftables, implantação verificada e documentação em 12 idiomas.
- **Bugs corrigidos (agrupados)**: segurança e privacidade (sem fallback silencioso, validação HTTP 2xx, saneamento e isolamento SOCKS); failsafe e bloqueios (fail-closed, mutex globais, watchdog e analisador separados); ACL e implantação (ACL estrita, `$LASTEXITCODE`, `verify_snort.ps1` e `uninstall_fortress.ps1` copiados por `install_fortress.ps1` e `setup-snort.ps1`); Snort (threshold, mutex, regras ajustadas e falso `2147946720` ignorado apenas com o watcher em execução); qualidade (CI, PSSA com 0 bloqueios, i18n anti-stub e validadores).
- **Mudanças de comportamento relevantes**: failsafe fail-closed por padrão (`FAILSAFE_ALLOW_FAILOPEN=1` para emergência); ACL de `C:\Snort` por escopos; bloqueios `Global\` sem `Users`; `nftables-fortress.sh` bloqueia DoH IPv6 em 443 TCP/UDP; a implantação copia `verify_snort.ps1` e `uninstall_fortress.ps1`; PSScriptAnalyzer sem bloqueios.
- **Notas de atualização**: o host mantém a versão 2.2.10 do `integrity-check.ps1` e dos scripts implantados; a próxima implantação sincroniza a 2.3.0 e regenera o manifesto. Novos arquivos: `config/public_suffix_list.dat` e `verify_snort.ps1` implantado. Continuam adiados F-25 (digests Docker), F-26 (riscos inerentes), F-36 (limpeza) e 4k-mini-3 (4 observações menores).

## 2.2.10 - encerramento de uma auditoria: Senha do painel, ACL temporário e traduções completas

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` já escreve a senha real (`$panelSecret`), limpa a memória e só escreve depois de um `icacls` verificado Se o ACL falhar, limpe o arquivo e aborte.
- **`snort-notify.ps1`**: `.curlcfg` ACL com SIDs reais (`S-1-5-32-544` em vez de `S-1-5-32-519` inexistente), criado vazio, blindado e verificado com `$LASTEXITCODE` antes de escrever credenciais `notify.env` também.
- **`lint:ps`**: Exclui `.git`, `node_modules` e `dist` CI alinha parseus, BOM e PSSA com o mesmo filtro.
- **`test_fortress.ps1`**: pausa final com execuções interativas e parâmetro `-Pause`.
- **i18N real**: `check-i18n.py` bloqueia resumos e requer paridade de seções, comprimento e versão. 12 famílias totalmente traduzidas para 12 idiomas e Wiki completo para 12 idiomas.
- **Operação**: Hashes SHA-256 100% idêntico entre re e `C:\Snort` (`.gitattributes`-set EOL CRLF) Rejeitado e documentado `C:\Snort` `VER_SNORT.exe` `AdGuardHome.exe` v1.0.2 assinado documentado contra pino v1.0.0 Manifesto recreado.

## 2.2.10 - auditoria completa: Privacidade fechada por falhas, instalador verificado e 12 idiomas

- A notificação do Snort do **falhou - fechou o**: com Tor ativo não há retorno silencioso para `https-direct` Apenas com `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. Tentando novamente com `--max-time 8`, credencial de meias rotativas, resfriamento de 60 e `[WARN]` sempre desenhado.
- **Controlado** instalador: Conjunto SHA-256 para AdGuard Home v1.0.0, Tor 16.0.4 e GoodbyeDPI 0.2.2 Obrigatório Authenticode do signatário do `AdGuardHome.exe` Falha fatal com código 1.
- Segredos **fora da** CLI: Passwords de ficheiros electrónicos com ACL exclusiva e destruída no `finally` Imediato ACL restritiva no `PANEL-CREDENCIALES.txt` e no `.env`.
- **Failsafe**: Sonda DNS UDP real com 6,5 s de tempo limite, tentativas e verificação de serviço / SOCKS antes de abrir regras anti-escape.
- **Snort unificado**: 55 regras ajustadas, rotação de log NSSM e `snort-notify.log`, cão de observação mutex / `Snort_Health`, `verify_snort.ps1` e `snort-manager.ps1` alinhados com `snort-fortress` v1.11.g.
- **Quality**: CI com BOM universal, bloqueio PSSA, verificação de versão, links e i18N 21 famílias documentais em 12 idiomas e Wiki atualizado.

## 2.2.9 - O `test_fortress.ps1` eleva-se e pára de dar erros falsos

- **Teste de autoelevação (`scripts/test_fortress.ps1`)**: se for executado sem a permissão de um Administrador, verifique o papel (`WindowsPrincipal.IsInRole`) e reinicie em uma janela elevada com UAC (`Start-Process -Verb RunAs`, `-NoExit` para preservar a saída). Se o UAC for cancelado, indique usando `COMPROBAR.cmd` ou PowerShell como administrador. Antes, o ACL do `C:\AdGuardHome` provocava "Acesso Rejeitado" e falhas falsas nos cheques 14, 16, 20, 21 e 23 (21 / 28) mesmo que o equipamento estivesse bem.
- **Verifique 16 mais seguro**: use `$env:FORTRESS_DIR` (por padrão `C:\AdGuardHome`) e `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` para evitar o aborto com permissão.
- **Auditoria e Changelog**: encontrado H8 em `AUDITORIA.md` / `AUDITORIA.en.md` e correção documentada em `CHANGELOG.md` / `CHANGELOG.en.md`.
- **Verificação**: `test_fortress.ps1`**28 / 28**alta, `integrity-check.ps1 -Verify`**49** inalterada e variedades e cópias de base regeneradas com `integrity-check.ps1 -Create` CI e CodeQL em verde.

## 2.2.8 - Snort mais forte e gerente completo

-  **55 regras locais (`config/local.rules`, `extras/snort/local.rules`)**: 23 novas regras (`SID 1000090` – `1000112`) para força bruta SSH / RDP, varreduras ICMP e inundação, acesso remoto de fora da LAN, Telnet / FTP / SMB / RDP / VNC / SSDP para a Internet, portas backdoor / C2 (`1337, 4444, 4445, 6667, 31337`), grande extração de ICMP, agentes do utilizador (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) e downloads `.exe` / `.ps1` / `.bat` por HTTP.
- **menos falso positivo**: `HOME_NET` inclui `224.0.0.0/4` multicast local e LAN SSDP / UPnP (`239.255.255.250:1900`) parar de marcar `1000100`. Novos filtros `event_filter` para todos os DIIs.
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)** 12 opções menu (status, alertas, regras e busca por SID, configuração, verificação, serviço, rotação, notificações ntfy, integridade, relatório completo, tarefas e ajuda detalhada) e modo direto `-Opcion N`.

## 2.2.7 - Monitoramento de snort com regras Rev 3

- **`verify_snort.ps1`**: Teste RDP para `$LOCAL_IP:3389` em Loopback (`SID 1000040`), envie `Host: wpad` para `SID 1000071` e verifique `SID 1000072` (`/wpad.dat` em `http_uri`).
- **Regras unificadas (`config/local.rules`, `extras/snort/local.rules`)**: 32 Rev 3 regras em ASCII com `$GATEWAY_IP` em vez do IP roteador fixo.

## 2.2.6 - DNS sem cortes quando Tor falha

- **Failsecure com sonda DNS real (`scripts/failsafe-dns.ps1`)**: verifique se o AdGuard Home não só abre a porta 53, mas também resolve nomes reais (UDP 53 para `127.0.0.1`). Se respondeu, mas não resolveu (DoH / Tor bridge), modo de emergência ativado com DNS público (`1.1.1.1` / `1.0.0.1`) e regras anti-leaking desabilitadas. Aposentar-se sozinho no `127.0.0.1` e reativar as regras.
- **Watchdog Reinicia Tor se a sua saída falhar (`scripts/watchdog.ps1`)**: após 2 auditorias seguidas com a saída da queda de Tor (mesmo que a porta 9050 permaneça aberta), redefinir o serviço `tor` com uma espera de 5 minutos entre reinícios.

## 2.2.5 - Instalação em um passo para iniciantes

- **Um único clique duplo (`INSTALAR-TODO.cmd`, `scripts/instalar-todo.ps1`)**: Um arremessador com UAC executa 8 passos, baixar AdGuard Home, Tor Expert Bundy e GoodbyeDPI de suas páginas oficiais, aplicar a fortaleza, instalar os serviços e verificar o resultado. O Snort é opcional e ela está a pensar no final. Se faltar, mostre o guia e não falhe.
- **Componentes e credenciais automáticas (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: download e extração idempotent de componentes (`-SoloLista`, `-Force`) e criação do usuário e senha do painel por `/control/install/configure`, sem navegador.
- **Senha fora dos registos**: `instalar-todo.log` não contém mais a senha do Painel. Apenas permanece em `C:\AdGuardHome\PANEL-CREDENCIALES.txt` e `config\.env`.
- **`LEEME-PRIMERO.txt`** com 4 etapas de instalação e `scripts/instalar-snort-opcional.ps1` com `extras/snort/`.

## 2.2.4 - Snort 2.9.x Win64 IDS nativo do Windows 11

- **Regras e Implantações Parâmetros (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: detecção passiva em NIC físico via Npcap coexistindo com `WinDivert` (GoodbyeDPI) com 27 regras (`SID 1000001` – `1000081`) para domínios monitorados, ICMP, Nmap (SYN / FIN / XMas / NULL / Payload), SSH / RDP, DNS / DoT, mDNS / LLMNR / NBT-NS e WPAD.
- Persistência, notificações e funcionamento (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`): Serviço NSSM `SnortIDS`, informação `ntfy` com cifra DPAPI usando Tor SOCKS5 com limite de taxa e higienização IP, rotação `alert.ids`, suíte de 1 clique e reversão completa.

## 2.2.3 - AdGuard Home v1.0.0 tarefa verificada e Failsafe sem aviso falso

- **Bootstrap oficial AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: Baixe ou atualize automaticamente `AdGuardHome.exe` para `v1.0.0` verificando sua SHA-256 oficial (com rollback e `--check-config` sem tocar `AdGuardHome.yaml` e `.env`) e atualizar a imagem Docker para `adguard/adguardhome:v1.0.0`.
- **Verificação 14 (`AdGuardHome_Fortress_Failsafe`) Correcção**: adiciona `-AtStartup` + `-RepetitionDuration` gatilho, incêndios primeiro executado durante a instalação e gerencia `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) no `scripts/test_fortress.ps1` para alcançar `28/28` na primeira instalação.

## 2.2.2 - Correção geral de erros e Roteiro 5.0.0

- **Perfil `privacy` operação de firewall sem conflitos**: Configuração automática do perfil em Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) e suporte `--unbound-uid` em Linux (`nftables-fortress.sh`).
- **AdGuard / Unbound / Tor /**Blaze: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, `private-address:` anti-reeling e regras `deny-any: yes` em Unbound, `NumEntryGuards 1` e `MaxCircuitDirtiness 600` em Tor e anti-DoH / WebRTC políticas para**Brave** com Chrome / Edge / Firefox.
- **Sentinel AI e** Ver: `data/checked_domains.json` mantém os hashes HMAC com 24 horas de TTL (com domínios claros), quarentena temporária (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), novos `scripts/audit-filter-lists.ps1` e `decoy_dns.js` com `crypto.randomInt`.
- Lançadores **e Docker**: Rejeitado `PATH` busca cega por `.cmd` / `.vbs` recipiente com `USER tor`, `cap_drop: ALL`, `read_only`, `no-new-privileges` e `adguard/adguardhome:v0.107.80`.
- **Documentação e roteiro**: `SECURITY.md`, `.gitattributes`, Wiki do GitHub sem `ipnathlp.dll.disabled` e novos [ROADMAP-5.0.0.md](ROADMAP-5.0.0.pt.md) para substituir antigos Roteiros.

## 2.2.1 - Revestimento de criptografia, DoH / Tor privacidade e cadeia de suprimentos

- **Bridge DoH / Tor (`scripts/doh-tor-bridge.js`)**: Sem o cabeçalho `User-Agent`,
*EDNS0 pavimentação* em 128 blocos de bytes (`--padding-block`, RFC 8467) e
RFC 1929 rotação periódica (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- * * `ControlPort 9051` protegido (`config/torrc.template`, `tor-bridges.ps1`,
`watchdog.ps1`) *: `CookieAuthentication 1` por padrão com suporte
Cookie / senha automático usando `Get-FortressTorAuthCommand`.
- * * bloqueio anti-bypass DoQ / IPS DoH (`install_fortress.ps1`,
`failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`,
`uninstall_fortress.ps1`, `nftables-fortress.sh`) *: `853/UDP` e
`443` TCP / UDP diretamente para a resolução pública conhecida DoH.
- * `.env` segredos com DPAPI (`scripts/protect-env-secrets.ps1`) e Gemini via
Tor (`scripts/ai_dns_guard.js`) *: Proteção de repouso com `DPAPI:<base64>`
(`LocalMachine`) e `AI_USE_TOR=1` *não conseguiu fechar* para chamadas da API Gemini.
- **Integridade Authenticode (`scripts/integrity-check.ps1`) e cadeia de abastecimento CI**:
Manipulação SHA-256 estendida para binários críticos com verificação
Authenticode, GitHub Actions definido pela análise imutável SHA, **CodeQL**,
**SLSA Provance** atstation in releases and Mermaid validator in CI.
- Suíte **com 28 verificações**: adiciona check 28 (`ControlPort` autenticado e
`DOQ_853` / Regras `DOH_IPs`).

## 2.2.0 - Rede e ligação Tor

- **Puente Tor assistido (`scripts/tor-bridges.ps1`)**: leitura bootstrap
por `ControlPort 9051` (`-EnsureControl`) e por `firstFailureAt` persistência
aplicar `snowflake` ou `obfs4` validando anteriormente com `tor.exe --verify-config` e
com Reversão `-Undo`.
- **Upstream Aposentadoria (`scripts/rotate-upstream.ps1`)** verificado: opt-in
(`UPSTREAM_ROTATION=1`, tarefa diária `AdGuardHome_Fortress_UpstreamRotate` para
04: 00), DNSSEC (`AD`), invariantes YAML rigorosos, `--check-config`
e rollback automático na porta 53.
- **Opt-in exterior (`scripts/fortress-alerts.ps1`)**: `ntfy`
(`https://` ou loopback) e Telegram (TLS 1.2 +) apenas equipamento / nível / código / hora
UTC sem consulta e dados de refrigeração `ALERT_MIN_INTERVAL`.
- **AntiLinux (`scripts/linux/nftables-fortress.sh`)** fuga: tabela
fortaleza ` por UID numérico de Tor (` -- tor- uid N `), ` -- dry- run ` y ` -- check '.
- Suíte **com 27 verificações**: acrescenta 24-27 verificações (`privacy`, alertas de opt-in,
ponte / saída Tor e rotação não deriva).

## Placa 2.1.0 - O e-mail sai do servidor DNS

- **Canal de Correio de Aposentadoria:** são excluídos `alert-email.ps1`, configuração
Mensagens SMTP e `.eml`. O correio é um assunto separado. O analisador
Registar os seus alertas em `data/analyzer-events.jsonl` e `analyzer.log`.
- **Analisador:** desaparece `-NoEmail` e
O estado do JSON continua o mesmo.
- **Suite:** permanece em 23 verificações.

## Parch 2.0.6 - analisador e correio privado

- **Analisador em tempo real:** tarefa `AdGuardHome_Fortress_Analyzer` cada
estado do `data/analyzer-state.json` minuto, eventos do `data/analyzer-events.jsonl`
e log `analyzer.log`. Reformas de serviços, DNS, firewall e reiniciar upstream
AdGuard depois de duas avarias e deixa rasto de cada reparação.
- Ponte **opcional 5336:** só é necessário se YAML o declarar. O perfil
atualmente usando Tor DNSPort `127.0.0.1:5350` Uma ponte legado quebrado não mais bloqueia
Cão de guarda e verificação 23.
- **Correio privado:** SMTP TLS com DPAPI e `.eml` local com ACL
Soldado. `config/alert-email.json` está fora do Git sem servidor SMTP,
O remetente e o destinatário não têm entrega externa, apenas mensagem local. Não sei.
não inclui nenhum crédito ou conta no pacote.
- Suite **: O** continua a ser 23 controlos. O 23 aceita 5350 ou a ponte
De acordo com a instalação a montante.

## Placa 2.0.5 - verificação e fechamento

A suíte completa retornou para **23 / 23** no Windows 11. O batimento cardíaco foi corrigido
e ACL de cão de guarda, acesso ao manifesto, NetBIOS pendentes e testes
Que eles poderiam dar falso positivo. Toda a prova está em
[`docs/VERIFICACION-2026-11-28.md`](VERIFICACION-2026-11-28.pt.md).

- **DNS final:** `127.0.0.1`. O DHCP foi testado com regras anti-escape abertas e
O roteador `192.168.0.1` rejeitou as consultas. Failsecure mantém `127.0.0.1`
para não quebrar a Internet.
- **Programas:** sistemas de utilização única foram consolidados em
`repair-system.ps1` `test-dhcp-mode.ps1` permanece como um diagnóstico com
Restauração automática.
- **Ensaios:** Suite Reforms Sai 1 com qualquer falha ou aviso t
reforço dos controlos de ligações externas, saída Tor, Failsafe activado,
E manifesta-te.

## A coisa mais importante

- **recursor próprio (Unbound)**: Perfil `privacy` que resolve de
A raiz com DNSSEC local sem Quad9 ou Cloudflare. Nenhum terceiro vê o padrão
Consulta. Requer baixar ZIP oficial Unbound e verificar a sua
SHA256 O instalador não pode baixar binário com uma face cega.
- **Bridge DoH / Tor**: AdGuard Home conversa com `127.0.0.1:5336` a ponte
(`doh-tor-bridge.js`) sobe `127.0.0.1:9050` para Quad9 DoH. Reformas
produção de `http_proxy`, que não abrange DNS dnsproxy. Sem
Se a ponte cair, o DNS está fechado.
- **Perfis DNS comutáveis**: `tor` (por omissão), `speed`, `censorship` e
`privacy`. O bloco `FORTRESS-UPSTREAM` é reescrito com encosto,
`--check-config` e validação automática de retrocesso. O velho YAML sem
marcadores são migrados mantendo filtros, usuários e outras chaves.
- **Placa antimanuseio**: ACL não lido, recuperação automática de
serviços, cão de observação com repetição a cada 5 minutos, guarda a cada 10 minutos,
Regras para painel / SOCKS / Controle / DNSPort / Unbound e SHA256
com restauração de script.
- **Privacidade do navegador:** Firefox com uma impressão digital uniforme (fuso horário)
UTC, idioma em -US), cookies isolados e WebRTC Chrome / Edge desativados sem
cookies de terceiros e WebRTC direto. Reversível.
- **Harden protocolos locais**: LLMNR, NetBIOS sobre TCP / IP, WPAD e
SMBv1 (servidor e cliente) desabilitado com status reversível e `-Undo`.
Fecha o envenenamento pelo nome e volta para a LAN.
- **Release 2.4.2 Confiável**: `workflow_dispatch` requer uma tag existente, faz
checkout exato, rejeita branches, calcula o título e verifica que ZIP
contém todos os arquivos versionados. Um trabalho de IC repete essa comparação
A cada empurrão.
- Suíte **com 23 verificações**: inclui ponte e ausência de
Ligações directas do AdGuard DNS.

## Instalação

```powershell
# Desde una PowerShell de administrador
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Perfil ativo (opcional, recomendado se sua prioridade é a privacidade):

```powershell
# 1. Descarga el ZIP oficial de Unbound para Windows y calcula su hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Despliega el resolutor (solo loopback, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Activa el perfil y reinicia AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

Para voltar ao perfil DoH por Tor: `apply-dns-profile.ps1 -Profile tor -Restart`.

## Actualização de 2.0.4 / 2.02 / 2.0.3

1. Copiar o `config/.env` (não perder).
2. Executa o instalador; mantém `AdGuardHome.yaml` existente, mas `-Force`.
3. Adicione `DNS_PROFILE=tor` ao seu `.env` (ou deixe o perfil escrever). A
O instalador migra o bloco DNS e registra automaticamente a ponte.
4. Executar `scripts\protect-fortress.ps1` para aplicar ACL, Guardian e
Um manifesto de integridade.
5. Reinicie e verifique com a suite de 23 pontos.
6. Se você atualizar de 2.0.2 ou 2.0.3, execute
`scripts\harden-network-protocols.ps1` e `scripts\repair-system.ps1`
(O instalador atualmente copia e aplica o endurecimento).
7. Reiniciar para completar NetBIOS / SMBv1 Rerun Suite e demanda
Saída 0 com 23 / 23.

## Verificação do pacote

O ZIP é gerado com `git archive` e o fluxo de trabalho compara com
`git ls-tree -r --name-only <tag>`: se um arquivo faltar ou permanecer, solte
Falhou. Verifiquem a integridade dele.

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## Histórico de embalagens

- **2.0.6** - Retirada de correio privado do analisador e Suite de projetos DNS
Sem alterações funcionais.
- **2.0.5** - analisador em tempo real, SMTP / DPAPI correio privado com `.eml`
Ponte local, opcional 5336 e verificação 23 adaptada para 5350 a montante.
- **2.0.4** - verificação completa 23 / 23, ACL / Heartbeat, multiforme, NetBIOS e
Testes rigorosos de aposentadoria. DNS final `127.0.0.1` aprovado após
verificar se o router rejeita o DHCP-DNS.
- **2.0.3** - patch de segurança de protocolos locais (LLMNR, NetBIOS, WPAD
e SMBv1) e DoH / Tor ponte para fechar dnsproxy DNS vazamento com
Verifica 22 e 23 da suite.
- **2.0.0** - manual de lançamento validado por tag, corpo calculado, ZIP comparado
com uma árvore versionada e uma dívida fechada de 2.0.1 (excepto para limpar `v2.0.0`,
requer Permissões de Repositório).
- **2.0.1** - o ZIP 2.0.0 foi incompleto (50 de 62 arquivos) porque o
pastas copiadas do fluxo de trabalho com uma lista manual. Agora use `git archive`.
- **2.0.0** - primeira versão com perfil Failsecure, `AI_MODE` e Docker.
