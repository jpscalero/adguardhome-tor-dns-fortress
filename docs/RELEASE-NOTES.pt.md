# Fortress DNS — notas de lançamento

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Este arquivo alimenta o corpo do lançamento (`body_path` em
> `.github/workflows/release.yml`). Ele é mantido **sem número de versão**: o
> fluxo de trabalho calcula `# Fortress DNS <tag>` e o antepõe, para que um novo
> lançamento nunca herde o número anterior.

Base `2.2.2` mais patch **`2.2.3`**: integração nativa passiva do **Snort 2.9.x Win64 IDS** (`scripts/setup-snort.ps1`, 27 regras em `config/local.rules`, observador push DPAPI/Tor `snort-notify.ps1`, rotação de logs `snort-logrotate.ps1`, monitoramento `watchdog.ps1`, `COMPROBAR_SNORT.cmd` em 1 clique e reversão `revert_snort.ps1`).

## 2.2.3 — Snort 2.9.x Win64 IDS nativo no Windows 11

- **Configuração automatizada e regras parametrizadas (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: captura passiva no adaptador físico de LAN via Npcap coexistindo com `WinDivert` (GoodbyeDPI), com 27 regras (`SID 1000001`–`1000081`) cobrindo domínios monitorados, ICMP, varreduras Nmap (SYN/FIN/XMAS/NULL/Payload), SSH/RDP, vazamentos DNS/DoT, mDNS/LLMNR/NBT-NS e WPAD.
- **Persistência, alertas e operações (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: serviço NSSM `SnortIDS`, notificações `ntfy` criptografadas com DPAPI roteadas via Tor SOCKS5 com limitação de taxa e sanitização de IP, rotação automatizada de `alert.ids`, verificação em 1 clique e reversão limpa.

## 2.2.2 — AdGuard Home v1.0.0 verificado e verificação limpa do Failsafe

- **Bootstrap oficial do AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: instala ou atualiza automaticamente `AdGuardHome.exe` para `v1.0.0` com verificação SHA-256, validação `--check-config` e reversão sem tocar em `AdGuardHome.yaml` nem em `.env`, e atualiza o Docker para `adguard/adguardhome:v1.0.0`.
- **Correção da verificação 14 da tarefa agendada Failsafe**: registra `-AtStartup` + `-RepetitionDuration`, executa `AdGuardHome_Fortress_Failsafe` na instalação e trata `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) em `scripts/test_fortress.ps1` para que instalações limpas passem `28/28`.

## 2.2.1 — Correções abrangentes de bugs e Roteiro 5.0.0

- **Perfil `privacy` / Unbound funcional**: coordenação automática de firewall por perfil entre scripts do Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) e suporte a `--unbound-uid` no Linux (`nftables-fortress.sh`).
- **Endurecimento de AdGuard / Unbound / Tor / Brave**: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, Unbound `private-address:` anti-rebinding + `deny-any: yes`, Tor `NumEntryGuards 1` + `MaxCircuitDirtiness 600` e políticas corporativas DoH/WebRTC do **Brave**.
- **AI Sentinel & Decoy**: `checked_domains.json` somente HMAC com TTL de 24 h (zero histórico de domínios em texto claro), quarentena expirável (`ai_quarantine.json`, `--list-blocked`, `--unblock`), `scripts/audit-filter-lists.ps1` e temporização de chamariz com `crypto.randomInt`.
- **Lançadores e Docker**: removido o fallback inseguro de `PATH` simples dos lançadores `.cmd`/`.vbs`; Docker executa como `USER tor` com `cap_drop: ALL`, `read_only`, `no-new-privileges` e `adguard/adguardhome:v0.107.80` fixado.
- **Documentação e Roteiro**: `SECURITY.md` puramente em espanhol, `.gitattributes`, GitHub Wiki limpo sem `ipnathlp.dll.disabled` e novo [ROADMAP-5.0.0.en.md](ROADMAP-5.0.0.pt.md) substituindo os arquivos de roteiro legados.

## 2.2.0 — Endurecimento criptográfico, privacidade DoH/Tor e cadeia de suprimentos

- **Ponte DoH/Tor (`scripts/doh-tor-bridge.js`)**: remove o `User-Agent` estático, adiciona RFC 8467 EDNS0 Padding de 128 bytes (`--padding-block`) e rotaciona credenciais RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- **`ControlPort 9051` protegido (`config/torrc.template`, `tor-bridges.ps1`, `watchdog.ps1`)**: `CookieAuthentication 1` ativado por padrão com autenticação automática por cookie/senha via `Get-FortressTorAuthCommand`.
- **Bloqueio de IP DoQ / DoH anticontorno (`install_fortress.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`, `uninstall_fortress.ps1`, `nftables-fortress.sh`)**: bloqueia `853/UDP` e tráfego direto TCP/UDP `443` para IPs conhecidos de resolvedores DoH públicos.
- **Segredos `.env` com DPAPI (`scripts/protect-env-secrets.ps1`) e IA roteada via Tor (`scripts/ai_dns_guard.js`)**: proteção em repouso via `DPAPI:<base64>` (`LocalMachine`) e tunelamento *fail-closed* `AI_USE_TOR=1` para chamadas à API do Gemini.
- **Integridade Authenticode (`scripts/integrity-check.ps1`) e cadeia de suprimentos de CI**: verificações SHA-256 + Authenticode em binários críticos, GitHub Actions fixadas por SHA, análise JS **CodeQL**, atestados de lançamento **SLSA Provenance** e validação de Mermaid no CI.
- **Suíte de 28 verificações**: adiciona a verificação 28 (autenticação `ControlPort` e regras `DOQ_853` / `DOH_IPs`).

## 2.1.0 — Endurecimento de rede e Tor

- **Pontes Tor assistidas (`scripts/tor-bridges.ps1`)**: inspeção de bootstrap via `ControlPort 9051` (`-EnsureControl`) e persistência de `firstFailureAt`; aplica `snowflake` ou `obfs4` somente após `tor.exe --verify-config` com reversão `-Undo`.
- **Rotação verificada de upstream (`scripts/rotate-upstream.ps1`)**: opcional (`UPSTREAM_ROTATION=1`, tarefa diária `AdGuardHome_Fortress_UpstreamRotate` às 04:00), sondagem DNSSEC (`AD`), invariantes YAML estritas, `--check-config` e reversão automática em falha na porta 53.
- **Alertas externos opcionais (`scripts/fortress-alerts.ps1`)**: `ntfy` (`https://` ou loopback) e Telegram (TLS 1.2+), enviando apenas host/nível/código/hora UTC, sem dados de consultas e com limitação de taxa `ALERT_MIN_INTERVAL`.
- **Antivazamento no Linux (`scripts/linux/nftables-fortress.sh`)**: tabela isolada `inet fortress` usando o UID numérico do Tor (`--tor-uid N`), `--dry-run` e `--check`.
- **Suíte de 27 verificações**: adiciona as verificações 24–27 (`privacy`, alertas opcionais, pontes/saída Tor e rotação sem desvios).

## Patch 2.0.6 — o e-mail sai do servidor DNS

- **Canal de e-mail removido:** `alert-email.ps1`, a configuração SMTP e as mensagens `.eml` foram removidos. O e-mail é um assunto separado; o analisador registra seus alertas em `data/analyzer-events.jsonl` e `analyzer.log`.
- **Analisador:** `-NoEmail` desaparece; as verificações, reparos e o estado JSON permanecem os mesmos.
- **Suíte:** continua com 23 verificações.

## Patch 2.0.5 — analisador e e-mail privado

- **Analisador em tempo real:** tarefa `AdGuardHome_Fortress_Analyzer` a cada minuto; estado `data/analyzer-state.json`, eventos `data/analyzer-events.jsonl` e log `analyzer.log`. Ele repara serviços, DNS, firewall e upstream; reinicia o AdGuard após duas falhas e deixa rastro de cada reparo.
- **Ponte opcional 5336:** exigida apenas se o YAML a declarar. O perfil atual usa a `DNSPort` do Tor `127.0.0.1:5350`; uma ponte legada quebrada não bloqueia mais o watchdog nem a verificação 23.
- **E-mail privado:** SMTP TLS com senha DPAPI e um `.eml` local com ACL privada. `config/alert-email.json` fica fora do Git; sem um servidor SMTP, remetente e destinatário não há entrega externa, apenas a mensagem local. Nenhuma credencial ou conta está incluída no pacote.
- **Suíte:** continua com 23 verificações; a verificação 23 aceita 5350 ou a ponte dependendo do upstream configurado.

## Patch 2.0.4 — verificação e encerramento

A suíte completa voltou a **23/23** no Windows 11. O batimento (*heartbeat*) e a ACL do watchdog, o acesso ao manifesto, o item pendente de NetBIOS e os testes que podiam dar falsos positivos foram corrigidos. Todas as evidências estão em [`docs/VERIFICACION-2026-11-28.en.md`](VERIFICACION-2026-11-28.pt.md).

- **DNS final:** `127.0.0.1`. O DHCP foi testado com as regras antivazamento abertas e o roteador `192.168.0.1` rejeitou as consultas; o failsafe mantém `127.0.0.1` para não quebrar a Internet.
- **Scripts:** os patches pontuais foram consolidados em `repair-system.ps1`; `test-dhcp-mode.ps1` permanece como diagnóstico com restauração automática.
- **Testes:** a suíte retorna saída 1 em qualquer falha ou aviso; as verificações para binds externos, saída Tor, failsafe ativo, hash e manifesto foram endurecidas.

## Destaques

- **Resolvedor recursivo próprio (Unbound)**: perfil `privacy` que resolve a partir da raiz com DNSSEC local, sem Quad9 nem Cloudflare. Nenhum terceiro vê o padrão de consultas. Exige baixar o ZIP oficial do Unbound e verificar seu SHA256; o instalador não baixa binários às cegas.
- **Ponte DoH/Tor**: o AdGuard Home conversa com `127.0.0.1:5336`; a ponte (`doh-tor-bridge.js`) sai por `127.0.0.1:9050` para o Quad9 DoH. Isso corrige o vazamento produzido por `http_proxy`, que não cobre o DNS do dnsproxy. Sem fallback direto; se a ponte cair, o DNS falha fechado (*fail-closed*).
- **Perfis de DNS alternáveis**: `tor` (padrão), `speed`, `censorship` e `privacy`. O bloco `FORTRESS-UPSTREAM` é reescrito com backup, validação `--check-config` e reversão automática. Arquivos YAML antigos sem marcadores são migrados preservando filtros, usuários e demais chaves.
- **Camada antiviolação**: ACL somente leitura, recuperação automática de serviço, watchdog repetindo a cada 5 minutos, guarda a cada 10 minutos, regras de entrada para painel/SOCKS/control/DNSPort/Unbound e um manifesto SHA256 com restauração de scripts.
- **Privacidade do navegador**: Firefox com impressão digital uniforme (fuso horário UTC, localidade en-US), cookies isolados e WebRTC desativado; Chrome/Edge sem cookies de terceiros ou WebRTC direto. Reversível.
- **Protocolos locais endurecidos**: LLMNR, NetBIOS sobre TCP/IP, WPAD e SMBv1 (servidor e cliente) desativados, com estado reversível e `-Undo`. Fecha o envenenamento de nomes e o relay NTLM na LAN.
- **Lançamento 2.0.2 confiável**: `workflow_dispatch` exige uma tag existente, faz checkout exatamente dessa tag, rejeita branches, calcula o título e verifica que o ZIP contém todos os arquivos versionados. Um job de CI repete essa comparação a cada push.
- **Suíte de 23 verificações**: inclui a ponte e a ausência de conexões DNS diretas a partir do AdGuard.

## Instalação

```powershell
# A partir de um PowerShell como administrador
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Perfil recursivo (opcional, recomendado se a privacidade for sua prioridade):

```powershell
# 1. Baixe o ZIP oficial do Unbound para Windows e calcule seu hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Implante o resolvedor (somente loopback, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Ative o perfil e reinicie o AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

Para voltar ao perfil DoH sobre Tor: `apply-dns-profile.ps1 -Profile tor -Restart`.

## Atualização a partir da 2.0.1 / 2.0.2 / 2.0.3

1. Copie `config/.env` (não o perca).
2. Execute o instalador; ele mantém o `AdGuardHome.yaml` existente, a menos que `-Force` seja usado.
3. Adicione `DNS_PROFILE=tor` ao seu `.env` (ou deixe o perfil gravá-lo). O instalador migra o bloco DNS e registra a ponte automaticamente.
4. Execute `scripts\protect-fortress.ps1` para aplicar a ACL, o guarda e o manifesto de integridade.
5. Reinicie e verifique com a suíte de 23 pontos.
6. Se atualizar a partir da 2.0.2 ou 2.0.3, execute `scripts\harden-network-protocols.ps1` e `scripts\repair-system.ps1` (o instalador já copia e aplica o endurecimento).
7. Reinicie para concluir NetBIOS/SMBv1; execute a suíte novamente e exija saída 0 com 23/23.

## Verificação do pacote

O ZIP é gerado com `git archive` e o fluxo de trabalho o compara com `git ls-tree -r --name-only <tag>`: se algum arquivo estiver faltando ou sobrando, o lançamento falha. Verifique sua integridade:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## Histórico de empacotamento

- **2.0.6** — e-mail privado retirado do projeto DNS; analisador e suíte 23/23 sem alterações funcionais.
- **2.0.5** — analisador em tempo real, e-mail privado SMTP/DPAPI com `.eml` local, ponte opcional 5336 e verificação 23 adaptada ao upstream 5350.
- **2.0.4** — verificação completa 23/23, ACL/heartbeat, manifesto, NetBIOS e testes estritos; reparo consolidado. DNS final `127.0.0.1` aprovado após confirmar que o roteador rejeita DHCP-DNS.
- **2.0.3** — patch de segurança para protocolos locais (LLMNR, NetBIOS, WPAD e SMBv1) e a ponte DoH/Tor para fechar o vazamento de DNS do dnsproxy, com as verificações 22 e 23 da suíte.
- **2.0.2** — lançamento manual validado por tag, corpo calculado, ZIP comparado com a árvore versionada e dívida da 2.0.1 encerrada (exceto excluir `v2.0.0`, o que exige permissões no repositório).
- **2.0.1** — o ZIP da 2.0.0 saiu incompleto (50 de 62 arquivos) porque o fluxo de trabalho copiava pastas de uma lista manual. Agora usa `git archive`.
- **2.0.0** — primeiro lançamento com failsafe, `AI_MODE` e perfil Docker.

---

## Atualização v2.2.9

Esta tradução é baseada na versão 2.2.3 guardada no backup local. As novidades 2.2.4–2.2.9 (instalador verificado por SHA-256/Authenticode, notificações Snort fail-closed via Tor, failsafe DNS tolerante, 55 regras Snort e 12 idiomas) estão em [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
