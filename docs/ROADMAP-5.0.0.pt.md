# Roteiro Principal: DNS Fortress 2.2.1 → 5.0.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Princípio orientador:** nenhuma versão é lançada por data de calendário ou por estética; cada marco avança apenas quando **todos** os critérios de saída possuem verificação automatizada em CI e verificações reais em `scripts/test_fortress.ps1`, sem sacrificar a estabilidade nem exagerar as garantias documentadas em [docs/LIMITS.en.md](LIMITS.pt.md).

## Linha de base atual (`2.2.1` em produção)

O núcleo atual já protege o plano DNS com garantias verificadas:

- **Pipeline DNS endurecido (`tor` / `speed` / `censorship` / `privacy`)**: AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` de 1 h apenas em RAM, `statistics` de 24 h) conectado a `doh-tor-bridge.js` (sem `User-Agent` estático, preenchimento EDNS0 RFC 8467 de 128 B, rotação de credenciais `IsolateSOCKSAuth` RFC 1929, Quad9 primário + fallback Cloudflare) ou a um **Unbound recursivo próprio** (`127.0.0.1:5335`, `private-address:` anti-rebinding, `deny-any: yes`, sincronização de firewall conforme o perfil e `--unbound-uid` no Linux).
- **Controlo e segredos protegidos**: `CookieAuthentication 1` obrigatório no `ControlPort 9051` do Tor (`NumEntryGuards 1`, `MaxCircuitDirtiness 600`), encriptação Windows DPAPI `LocalMachine` para `config/.env` (`protect-env-secrets.ps1`), bloqueio de saída para DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IPs públicos de DoH na porta `443`, políticas anti-DoH e WebRTC para Chrome/Edge/Brave/Firefox, lançadores imunes a sequestro de PATH e contentores Docker endurecidos (`USER tor`, `cap_drop: ALL`, `read_only`).
- **Sentinela de IA e Chamariz que preservam a privacidade**: chamadas à API Gemini encapsuladas através de Tor SOCKS5 (`AI_USE_TOR=1`, fail-closed), cache de domínios apenas por HMAC (`data/checked_domains.json`), quarentena limitada por TTL (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), auditor de listas de filtros externas (`audit-filter-lists.ps1`) e gerador de chamarizes com jitter triangular por CSPRNG (`crypto.randomInt`).
- **Cadeia de fornecimento verificada**: todas as GitHub Actions fixadas por SHA de commit imutável, atestações criptográficas SLSA Provenance nas releases, análise JS **CodeQL**, verificador de colisões `[switch]` por AST, validador Mermaid em CI e suíte de **28 verificações**.

---

## Arquitetura Evolutiva rumo à 5.0.0

```mermaid
flowchart LR
    V22["v2.2.1<br/>Núcleo DNS+Tor+DPAPI<br/>(Atual)"] --> V23["v2.3.0<br/>Endpoint Windows +<br/>Observabilidade Loopback"]
    V23 --> V24["v2.4.0<br/>Cadeia de Fornecimento Verificada +<br/>Sandbox CI + Fuzzing"]
    V24 --> V30["v3.0.0<br/>Paridade systemd Linux +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>Sharding Multi-DoH +<br/>ODoH + Pós-Quântico"]
    V35 --> V40["v4.0.0<br/>Killswitch de Kernel WFP +<br/>Hora Tor + Anti-Forense"]
    V40 --> V50["v5.0.0<br/>Arti Rust + Vanguards +<br/>Gateway Whonix Hyper-V"]
```

---

## Resumo de Versões até 5.0.0

| Versão | Pilar central | Objetivo principal |
|---|---|---|
| **2.3.0** | Endurecimento de endpoint Windows e visibilidade sem telemetria | Bloqueio de SMHNR, monitorização de `hosts`/proxy/eventos de firewall, modo Portal Cativo, painel loopback, Pester |
| **2.4.0** | Cadeia de fornecimento verificada e testes adversariais | SBOM CycloneDX, OpenSSF Scorecard, binários GPG/SHA, fuzzing DNS, Sandbox CI |
| **3.0.0** | Paridade nativa Linux/Router e privilégio mínimo | Unidades `systemd`, gateway OpenWrt/VLAN, contas `NT SERVICE`, `AllSigned`, manifesto HMAC |
| **3.5.0** | Anonimato DNS distribuído e criptografia pós-quântica | Sharding multi-resolvedor, ODoH RFC 9230, fixação SPKI, `X25519MLKEM768` |
| **4.0.0** | Killswitch ao nível do kernel (WFP) e anti-forense completa do host | Saída `default-deny` no kernel, sincronização horária Tor/NTS, sem `hiberfil.sys`/NCSI, aleatorização MAC |
| **5.0.0** | Fortaleza autónoma compartimentada máxima | **Arti** (Rust) + `vanguards`, VM gateway Tor Hyper-V estilo Whonix, modo amnésico apenas em RAM, eBPF Linux, IA 100% local |

---

## 2.3.0 — Endurecimento de Endpoint Windows e Observabilidade sem Telemetria (menor)

Fecha fugas nativas do Windows em torno da camada DNS e expõe visibilidade 100% local sem telemetria de saída.

- [ ] **Desativar *Smart Multi-Homed Name Resolution (SMHNR)* e devolução DNS do Windows** em `scripts/harden-network-protocols.ps1`: impor `DisableSmartNameResolution = 1` e `UseDomainNameDevolution = 0` com reversão completa via `-Undo`, travando consultas paralelas fora de banda através de adaptadores Wi-Fi/Ethernet/VPN/Hyper-V.
- [ ] **Monitorização anti-sequestro para `hosts`, proxy/PAC do sistema e eventos de firewall em tempo real**:
  - Vigiar `%SystemRoot%\System32\drivers\etc\hosts`, `ProxyEnable`, `AutoConfigURL` (PAC) e `WinHttpSettings` contra adulterações silenciosas fora do AdGuard Home.
  - Subscritor do Registo de Eventos (`4946`/`4947`/`4948` e eventos de estado de serviço) restaurando controlos antifuga em segundos em vez de esperar até 10 minutos pela tarefa de guarda.
- [ ] **Modo Portal Cativo temporizado (`scripts/captive-portal.ps1 -Minutes 5`)**: desvio temporário seguro para iniciar sessão em Wi-Fi de hotel/aeroporto com temporizador obrigatório de bloqueio automático rígido (impossível de esquecer aberto), além de limpeza completa de sockets/cache ao rearmar.
- [ ] **Observabilidade exclusiva em loopback (estritamente `127.0.0.1`)**:
  - `scripts/fortress-status.ps1` (`npm run status`): vista instantânea de estado da latência em `53`/`5336`/`9050`, estado de segredos DPAPI, estado da firewall do perfil, resumo da quarentena de IA e auditoria de listas de filtros.
  - Painel estático HTML+JSON e exportador Prometheus loopback opcional (`METRICS_PORT` vinculado estritamente a `127.0.0.1`).
- [ ] **Suíte de testes Pester e idempotência do instalador**: testes automatizados em CI para `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor`/`privacy`), `-DryRun`, e execuções consecutivas de `install_fortress.ps1` verificando zero tarefas/regras duplicadas.

**Critérios de saída (2.3.0):** SMHNR e proxy/hosts verificados em `test_fortress.ps1` (**32/32**), rearme automático de `captive-portal.ps1` testado, painel/métricas vinculados exclusivamente a `127.0.0.1`, e suíte Pester verde em CI (`windows-latest`).

---

## 2.4.0 — Cadeia de Fornecimento Verificada, Fuzzing e Integração em Sandbox (menor)

Estende a confiança na origem dos binários de terceiros através de empacotamento determinístico e fuzzing adversarial contínuo.

- [ ] **Bootstrap criptográfico de binários (`scripts/bootstrap-binaries.ps1`)**: verificação automatizada da **assinatura GPG do Tor Project** (Tor Expert Bundle), verificação de **`SHASUMS256.txt.sig` do Node.js**, e resumos assinados fixados para AdGuard Home, Unbound e GoodbyeDPI (falha fechada perante qualquer divergência).
- [ ] **SBOM CycloneDX + Compilações Reprodutíveis Determinísticas**: emitir `fortress-vX.Y.Z.sbom.json` em `release.yml`, construir arquivos ZIP determinísticos com carimbos temporais normalizados (`SOURCE_DATE_EPOCH`) e ordenação canónica, e publicar com atestações SLSA Provenance.
- [ ] **OpenSSF Scorecard + commits/tags assinados**: integrar o Scorecard em CI (objetivo `>= 8.5`), impor fluxo de tags/commits Git assinados e regras de proteção do ramo `main`.
- [ ] **Fuzzer de analisador DNS e preenchimento RFC 8467**: suíte contínua de fuzzing (`fuzz-dns.js`) bombardeando `doh-tor-bridge.js` com cabeçalhos DNS malformados, ponteiros de compressão cíclicos, comprimentos limite e tramas SOCKS5 corrompidas.
- [ ] **Integração ponta a ponta em Windows Sandbox (`.wsb`) / VM de CI + STRIDE/LINDDUN formal**:
  - Sandbox `.wsb` reprodutível executando *instalação → `test_fortress.ps1` → desinstalação → verificação de estado limpo*.
  - Atualizar [docs/THREAT-MODEL.en.md](THREAT-MODEL.pt.md) com uma matriz formal **STRIDE / LINDDUN** ligando cada ameaça ao respetivo ID de verificação automatizada.

**Critérios de saída (2.4.0):** zero transferências de binários não verificados, ZIP reprodutível verificado em CI (`zip1.sha256 == zip2.sha256`), `npm run test:fuzz` sem falhas (crashes), e SBOM assinado anexado às Releases.

---

## 3.0.0 — Paridade Nativa Linux, Privilégio Mínimo e Assinatura de Código (maior)

Evolui a fortaleza para uma plataforma multi-SO com separação estrita de privilégios e execução obrigatória de scripts assinados.

- [ ] **Paridade nativa Linux (`systemd`, sem necessidade de Docker)**:
  - Unidades isoladas (`DynamicUser=yes`, `ProtectSystem=strict`, `ProtectHome=yes`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, `SystemCallFilter=@system-service`) para `fortress-doh-bridge`, `fortress-watchdog`, `fortress-failsafe`, `fortress-ai-guard` e `fortress-decoy`.
  - Arbitragem nativa do `systemd-resolved` (`DNSStubListener=no`) e integração estreita com `scripts/linux/nftables-fortress.sh` (`--tor-uid` e `--unbound-uid`).
- [ ] **Perfil Gateway LAN / OpenWrt / Raspberry Pi**:
  - Implementação como firewall DNS de perímetro para redes domésticas/empresariais: `DNAT` transparente na porta `53` entre VLANs de convidados/IoT/principal para que dispositivos fechados (Smart TVs, telemóveis, consolas) não possam contornar a filtragem.
- [ ] **Contas de serviço virtuais Windows (`NT SERVICE\...`)**: retirar a ponte DoH, o Chamariz e a Sentinela de IA de `SYSTEM`/tokens de utilizador interativos para SIDs de serviço estritamente delimitados com ACLs de privilégio mínimo em `data\` e `logs\`.
- [ ] **Execução `AllSigned` + manifesto assinado HMAC-DPAPI**:
  - Provisionamento de certificado local de assinatura de código (`New-FortressSigningCert` com chave privada DPAPI/TPM não exportável) para assinar os ficheiros `.ps1` implementados e substituir `-ExecutionPolicy Bypass` por `-ExecutionPolicy AllSigned` em todas as tarefas agendadas.
  - Autenticar `fortress.manifest.json` com uma chave **HMAC-SHA256 protegida por DPAPI** para que nem um processo administrador oportunista possa recalcular o hash de scripts adulterados sem ser detetado.
- [ ] **Esquema declarativo unificado v3**: contrato versionado `fortress.config.json` permitindo atualizações sem perdas entre Windows e Linux.

**Critérios de saída (3.0.0):** os daemons auxiliares nunca correm desnecessariamente como `SYSTEM`, zero tarefas `.ps1` não assinadas no Agendador do Windows, implementações Linux/OpenWrt verificadas e migração sem perdas a partir de `2.x`.

---

## 3.5.0 — Anonimato DNS Distribuído, ODoH e Criptografia Pós-Quântica (menor)

Elimina qualquer observador único a montante e protege as sessões DoH contra futura desencriptação quântica.

- [ ] **Sharding determinístico multi-resolvedor**: particionar domínios de forma consistente via HMAC com sal através de múltiplas jurisdições independentes (Quad9 Suíça, Mullvad Suécia, DNS.SB Alemanha, Wikimedia, AdGuard, LibreDNS) sobre circuitos Tor disjuntos para que **nenhum fornecedor DoH único** veja alguma vez o perfil completo de navegação.
- [ ] **Oblivious DoH (ODoH — RFC 9230) sobre Tor**: consultas DNS encriptadas ponta a ponta por HPKE dentro de `doh-tor-bridge.js` encaminhadas através de servidores relay e target ODoH separados (o relay vê apenas o nó de saída Tor sem a consulta; o target vê apenas a consulta sem ligação à origem ou ao circuito).
- [ ] **Fixação Criptográfica SPKI + TLS Híbrido Pós-Quântico (`X25519MLKEM768`)**:
  - Fixar hashes SPKI SHA-256 primário e de reserva por servidor a montante para travar CAs maliciosas ou nós de saída Tor comprometidos.
  - Preferir troca de chaves híbrida pós-quântica sempre que suportada pelo Node/OpenSSL contra ataques *"recolher agora, desencriptar depois"*.
- [ ] **Anti-rebinding ao nível da ponte + cache TTL desacoplada com jitter**: descartar IPs privados RFC1918/ULA devolvidos para domínios públicos mesmo no modo `tor`, e suavizar os tempos de atualização otimista da cache na camada da ponte.
- [ ] **Chamariz realista de 2.ª Geração**: curvas de atividade diurnas, rajadas realistas (*domínio da página + sub-recursos CDN reais*) e sementeira criptográfica do PRNG por instalação para que cada nó fortaleza emita uma assinatura de tráfego distinta.

**Critérios de saída (3.5.0):** testes automatizados ODoH RFC 9230 e testes negativos de fixação SPKI, anti-rebinding da ponte verificado, e sharding multi-fornecedor com visibilidade zero de qualquer fornecedor único.

---

## 4.0.0 — Isolamento de Rede no Kernel (WFP), Hora Tor e Anti-Forense (maior)

Bloqueia toda a pilha de rede dentro do kernel do Windows e fecha canais laterais bem como vetores de persistência forense.

- [ ] **Killswitch ao nível do kernel Windows Filtering Platform (WFP)**:
  - Política de saída WFP reversível e opt-in em **`default-deny`**: descarta todo o tráfego de saída não-loopback exceto `tor.exe` (ou `Unbound` explicitamente delimitado em `privacy`), DNS em loopback (`53`) e uma lista de permissões explícita de aplicações assinadas.
  - Impede que navegadores, telemetria ou malware escapem através de IPs literais, proxies incorporados ou portas DoH não padrão.
- [ ] **Sincronização horária anónima sem fugas (`sdwdate` / NTS sobre Tor)**:
  - Desativar a sincronização em texto simples com `time.windows.com` e derivar a hora fidedigna (crítica para Tor/TLS/DNSSEC) a partir da mediana dos cabeçalhos HTTPS `Date` em circuitos Tor disjuntos ou através de **Network Time Security (NTS)** autenticado.
- [ ] **Supressão de telemetria NCSI e anti-forense completa do host**:
  - Mudar as sondas **NCSI** do Windows (`msftconnecttest.com`) para modo passivo/local para que os adaptadores nunca emitam sinalização ao ligar.
  - Desativar a hibernação (`hiberfil.sys` contém instantâneos da RAM incluindo o registo de consultas em memória), ativar `ClearPageFileAtShutdown = 1`, verificar o estado TPM+PIN do BitLocker, e verificar a **aleatorização de MAC Wi-Fi** por SSID na suíte de testes.
- [ ] **Controlo WebRTC / QUIC por processo e servidor DoT/DoH interno opcional**: proteções granulares contra fugas WebRTC/QUIC e endpoint local opcional DoT (`853`) / DoH (`443`) assinado por CA local para clientes móveis modernos na LAN.

**Critérios de saída (4.0.0):** captura de pacotes na placa de rede física comprova zero tramas DNS, NTP ou NCSI em texto simples fora do Tor com WFP ativado; ausência verificada de `hiberfil.sys` e de artefactos forenses em disco.

---

## 5.0.0 — Fortaleza Autónoma Máxima: Arti (Rust), Vanguards e Gateway Hyper-V estilo Whonix (maior)

Culminação arquitetural projetada para resistir mesmo ao comprometimento em espaço de utilizador na estação de trabalho anfitriã, combinando segurança de memória, compartimentação física/virtual e autonomia sem nuvem.

- [ ] **Motor Tor Rust de nova geração (`Arti`) + `vanguards`**:
  - Migração modular do `tor.exe` em C para o daemon Rust seguro em memória **Arti** do Tor Project com isolamento nativo de fluxos e defesa de camada de circuito `vanguards` contra descoberta de guardas e ataques Sybil temporais.
- [ ] **Gateway Tor Hyper-V / WSL2 compartimentado (`Fortress-Gateway VM`, modelo Whonix)**:
  - Micro-VM Linux automatizada como gateway isolando Tor/Arti + `nftables` + AdGuard Home + ponte DoH/ODoH.
  - A estação de trabalho Windows liga-se exclusivamente a um comutador virtual interno **sem qualquer rota da placa de rede física para a Internet**: mesmo que malware ou um navegador comprometido contorne os controlos locais do Windows, carece fisicamente de qualquer caminho de rede que contorne a VM Gateway Tor.
- [ ] **Perfil Amnésico Efémero apenas em RAM (`Amnesic Profile`)**:
  - Executa caches, `checked_domains`, `ai_quarantine`, configuração de execução e registos inteiramente dentro de um volume RAMDisk encriptado com **zero escritas em SSD/NVMe** e limpeza criptográfica (zeroização) das chaves ao encerrar.
- [ ] **Aplicação Linux eBPF / LSM + Sentinela de IA Local sem Nuvem**:
  - Filtros de kernel `eBPF` por cgroup/UID bloqueando exfiltração encoberta de DNS/DoH/ICMP no Linux mesmo a partir de binários de utilizador comprometidos.
  - Motor de deteção DGA e beacons C2 totalmente offline executando inferência local quantizada (ONNX / Ollama em loopback < 300 MB RAM) com zero transmissão externa de metadados ou hashes.
- [ ] **Suíte Abrangente de Certificação v5.0 (60+ verificações + Auditoria Externa)**:
  - Auditoria ao vivo ponta a ponta cobrindo isolamento Hyper-V, política de kernel WFP, Arti/vanguards, ODoH, fixação SPKI, aleatorização MAC, sincronização horária Tor, zero escritas em disco e integridade `AllSigned` + HMAC.

**Critérios de saída (5.0.0):** resistência reproduzível a desvios contra processos não privilegiados do host e navegadores comprometidos sob isolamento Hyper-V + WFP; verificação de zero escritas em disco em modo amnésico; zero chamadas externas em texto simples ou chamadas obrigatórias à nuvem; suíte **60/60** verde em Windows e Linux.

---

## Ideias Avaliadas e Rejeitadas (ou Estritamente Delimitadas)

- **Bloqueio global incondicional de `443/UDP` (todo o QUIC)**: parte o YouTube, HTTP/3 e videoconferências legítimas. Desde a `2.2.x`, **`443/UDP` é bloqueado estritamente para IPs públicos de DoH conhecidos** em conjunto com `853/UDP` (DoQ); a política QUIC por aplicação chega na `4.0.0`.
- **VPN comercial dupla sobre Tor sem compartimentação**: aumenta a latência e introduz um ponto de confiança centralizado sem melhorar o anonimato face a circuitos Tor de 3 saltos.
- **Mutar mapeamentos de DLLs protegidas do sistema Windows (`ServiceDll` / `ipnathlp.dll.disabled`)**: viola [SECURITY.en.md](../SECURITY.en.md) e parte nas atualizações do Windows. A arbitragem da porta `53` utiliza estritamente as definições DNS nativas de `SharedAccess` (`IcsDnsEnabled = 0`) ou compartimentação WFP/Hyper-V.

---

## Atualização v2.2.9

Esta tradução é baseada na versão 2.2.3 guardada no backup local. As novidades 2.2.4–2.2.9 (instalador verificado por SHA-256/Authenticode, notificações Snort fail-closed via Tor, failsafe DNS tolerante, 55 regras Snort e 12 idiomas) estão em [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
