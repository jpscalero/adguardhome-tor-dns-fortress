# Mestre do Roteiro: DNS 2.2.10 → 5.0.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Princípio orientador:**Nenhuma versão é publicada por data ou por cosméticos Cada marco avança apenas como**todos os critérios de saída** têm verificação automática de CI e Suite real (`scripts/test_fortress.ps1`), sem sacrificar estabilidade ou prometer falsas garantias no [docs/LIMITS.md](LIMITS.pt.md).

## Situação actual (base de produção `2.2.10`)

O núcleo atual atualmente resolve o plano DNS com garantias verificadas:

-  **DNS blindado (`tor` / `speed` / `censorship` / `privacy`)**: AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 hora de RAM, `statistics` 24 h) ligado à ponte `doh-tor-bridge.js` (`User-Agent` Reforma *EDNS0 pavimentação* RFC 8467 a 128 B, RFC 1929 rotação `IsolateSOCKSAuth`, Quad9 primário + backup de nuvem) ou um **Unbound Reforma** (`127.0.0.1:5335`, anti-negação `private-address:`, `deny-any: yes`, firewall automático e suporte Linux `--unbound-uid`).
-  **Endureça o monitoramento e segredos**: `CookieAuthentication 1` exigido em Tor (`ControlPort 9051`, `NumEntryGuards 1`, `MaxCircuitDirtiness 600`), criptografia DPAPI `LocalMachine` em `config/.env` (`protect-env-secrets.ps1`), bloqueio anti-bypass DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IPS DoH em `443`, Chrome / Edge / Brave / Firefox sem DoH ou WebRTC direto, jarros sem olhar para cima inseguro `PATH` e recipientes endurecidos (`USER tor`, `cap_drop: ALL`, `read_only`).
- **A e uma assinatura privada**: Consultas com Gemini sintonizadas por Tor SOCKS5 (`AI_USE_TOR=1`, Fechamento de Falhas), HMAC (`data/checked_domains.json`), quarentena temporária com TTL (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), curador de listas externas (`audit-filter-lists.ps1`) e gerador de iscas com CSPRNG (`crypto.randomInt`) e distribuição triangular.
- **IDS da máquina e exibição** sem fricção: Snort 2.9.x Win64 em modo passivo (`2.2.3`, 27 regras, serviço `SnortIDS`, alertas `ntfy` via Tor, rotação e reversão) e instalação com um único clique duplo (`2.2.10`, `INSTALAR-TODO.cmd`, downloads oficiais e assistência API AdGuard).
- **Supply Chain verificado**: Todas as GitHub Actions estabelecidas por imutáveis SHA, SLSA Provenance criptographic atstation Reforms,**CodeQL**JS, AST detection of `[switch]` colisions, Mermaid validator and**Suite 28** checks.

---

## Arquitetura evolutiva cerca de 5.0.0

```mermaid
flowchart LR
    V22["v2.2.10<br/>DNS+Tor+DPAPI+Snort<br/>(Atual)"] --> V23["v2.3.0<br/>Endpoint Windows +<br/>observabilidade loopback"]
    V23 --> V24["v2.4.0<br/>SBOM + builds reproduzíveis +<br/>sandbox CI + fuzzing"]
    V24 --> V30["v3.0.0<br/>Paridade Linux systemd +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>Sharding multi-DoH +<br/>ODoH + pós-quântico"]
    V35 --> V40["v4.0.0<br/>Killswitch de kernel WFP +<br/>hora Tor + antiforense"]
    V40 --> V50["v5.0.0<br/>Arti em Rust + Vanguards +<br/>gateway Hyper-V Whonix"]
```

---

## Resumo das versões até 5.0.0

| Versão | Coluna principal | Alvo chave |
|---|---|---|
| **2.3.0** | Endpoint Windows e visibilidade sem telémetro | SMHNR, monitoramento `hosts` / proxy, Causing Portal, Loopback Panel, Pester |
| **2.4.0** | Cadeia de abastecimento controlada e testes extremos | SBOM CycloneDX, Scherecard, binários GPG / SHA, fuzzy, Sandbox CI |
| **3.0.0** | Linux / Ruster Paridade e privilégio mínimo | `systemd`, VLAN / OpenWrt Units, `NT SERVICE`, contas `AllSigned`, variedade HMAC |
| **3.5.0** | Criptografia redistribuída de DNS e pós-quantum | Trote multioperatório, ODOH RFC 9230, Spinning SPKI, `X25519MLKEM768` |
| **4.0.0** | Killswitch do kernel (WFP) e da máquina anti-forensic completa | `default-deny` cortado em kernel, hora por Tor / NTS, sem `hiberfil.sys` / NCSI, MAC randomizado |
| **5.0.0**| Forte máximo de compartimentos autónomos |**Arti** (Rust) + motor `vanguards`, tipo de portador Hyper-V isolado Whonix, RAM-only, eBPF Linux, A 100% local |

---

## 2.3.0 - Endpoint Windows e visibilidade sem telemetrias (menor)

Feche os vazamentos nativos que o próprio Windows traz sobre DNS e dar visibilidade local 100% sem enviar telemetria externa.

- [ ] ***Smart Resolução de Nomes Multi-Armados (SMHNR)* e DNS** em `scripts/harden-network-protocols.ps1`: para definir `DisableSmartNameResolution = 1` e `UseDomainNameDevolution = 0` com reversão completa via `-Undo`, evitando consultas paralelas silenciosas fora do caminho primário como eles coexistem com Wi-Fi, Ethernet, VPN ou Hyper-V.
- [ ] **Vigilância anti-`hosts` sequestro, Proxy sistema e Firewall eventos em tempo real**:
  - Para detectar modificações não autorizadas em `%SystemRoot%\System32\drivers\etc\hosts`, `ProxyEnable`, `AutoConfigURL` (PAC) e `WinHttpSettings`.
  - Subscritor de luz de log de eventos (IDs `4946` / `4947` / `4948` e mudanças de status de serviço) para restaurar regras anti-escape em segundos em vez de esperar 10 minutos para o Guardião.
- [ ] **Modo temporário para causas (`scripts/captive-portal.ps1 -Minutes 5`)**: pausa segura para ser autenticada em redes de hotéis, aeroportos ou trens com horários necessários de autoReativação (impossível de esquecer a fortaleza aberta) e purga livre de soquetes / cache em close.
- [ ] Monitorização **Loopback sem telemetria (`127.0.0.1` exclusivamente)**:
  - `scripts/fortress-status.ps1` (`npm run status`): Resumo instantâneo da latência `53` / `5336` / `9050`, estado secreto DPAPI, regras de perfil, último estado da IA Sentinel e auditoria de filtro.
  - Painel Estático Local HTML + JSON e Prometheus Meter Exportador Opcional Loopback (`METRICS_PORT` em `127.0.0.1`, nunca exposto à LAN).
- [ ] **Suite Pester + monitorização da potência**: Testes automáticos de `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor` / `privacy`), `-DryRun` e dupla execução de `install_fortress.ps1` sem duplicação de tarefas e regras.

**Critérios de saída (2.3.0):**SMHNR e proxy / hosts monitorados em `test_fortress.ps1` (**32 / 32**), `captive-portal.ps1` testado com fechamento automático, Painel / Prometeu verificado apenas em `127.0.0.1` e Pister Suite Verde em CI (`windows-latest`).

---

## 2.4.0 - Cadeia de suprimentos relatada, integração fuzzy e real (menor)

Expandir a confiança de origem de binários externos para reprodução e testes adversos contínuos.

- [ ] **Binário de criptografia unificado (`scripts/bootstrap-binaries.ps1`)**baixar e verificar: um funcionário**Verificação de sinais GPG no Projecto Tor**(Tor Expert Bundle), `SHASUMS256.txt.sig` oficial**Node.js** e hashes / assinaturas de variedades assinadas para AdGuard Home, Unbound e GoodbyeDPI (um aborto no modo Fechado por Falha se algum sinal falhar).
- [ ] **SBOM CycloneDX + Reducíveis**: gerar `fortress-vX.Y.Z.sbom.json` em `release.yml`, embalar ZIP com ordem e datas canônicas (`SOURCE_DATE_EPOCH`) para monitoramento bit-a-bit `SHA256` e publicar ambos os artefatos com SLSA Atstation Provenance.
- [ ] **OpenSSF Scherecard + compromissos e etiquetas** assinadas: integrar Scherecard em CI com `>= 8.5` alvo, documento SSH / GPG fluxo de assinatura necessário para regras de manutenção e proteção em `main`.
- [ ] **Fuzing do analisador DNS e batendo RFC 8467**: Bateria automatizada (`fuzz-dns.js`) liberando milhares de pacotes DNS malformados, ponteiros de tablets cíclicos, comprimentos de borda e laços SOCKS5 corruptos em `doh-tor-bridge.js`.
- [ ] **Integração isolada no Windows Sandbox (`.wsb`) / VM de CI + STRIDE formal**:
  - Ambiente `.wsb` Reducible que executa ciclo completo *instalar → `test_fortress.ps1` → Desinstalar → verificar o estado claro*.
  - Atualizando [docs/THREAT-MODEL.md](THREAT-MODEL.pt.md) com a matriz formal **STRIDE / LINDDUN** ligando cada ameaça diretamente ao ID de teste Suite.

Critérios de saída **(2.4.0):** zero downloads sem verificação criptográfica, DIY Reducible Building (`zip1.sha256 == zip2.sha256`), Fusing Without Crashes no `npm run test:fuzz` e SBOM assinados junto ao Release.

---

## 3.0.0 - Paridade real do Linux, privilégio mínimo e código assinado (maior)

Transforma a fortaleza em uma plataforma multi-sistema com estrita separação de privilégios e monitoramento de desempenho nativo.

- [ ] Paridade nativa **Linux (`systemd` sem Docker)**:
  - Serviços Harden (`DynamicUser=yes`, `ProtectSystem=strict`, `ProtectHome=yes`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, `SystemCallFilter=@system-service`) para `fortress-doh-bridge`, `fortress-watchdog`, `fortress-failsafe`, `fortress-ai-guard` e `fortress-decoy`.
  - `systemd-resolved` (`DNSStubListener=no`) suporte nativo e integração automática com `scripts/linux/nftables-fortress.sh` (`--tor-uid` e `--unbound-uid`).
- [ ] **Perfil Gateway LAN / OpenWrit / Raspberry Pi**:
  - Aposentadoria como firewalls de rede perimetral DNS local: captura transparente (`DNAT` porta `53` para AdGuard Home no gateway) por VLAN (main, guest, IoT / Smart TV) impedindo dispositivos fechados de usar seu próprio DNS.
- [ ] **Contas de Serviço Virtual no Windows (`NT SERVICE\...`)**: remover DoH, Decoy e Ponte de IA Sentinel do `SYSTEM` ou usuário interativo para contas de serviço de privilégio mínimo com acesso exclusivo ACL ao `data\` / `logs\`.
- [ ] **Execução `AllSigned` + HMAC-DPAP** assinado:
  - Gerador de certificado de assinatura local seguro (`New-FortressSigningCert`) com chave privada protegida por DPAPI / TPM não exportação para assinar todos os `.ps1` em exibição e substituir `-ExecutionPolicy Bypass` por `-ExecutionPolicy AllSigned` para todas as tarefas agendadas.
  - Substitua o `fortress.manifest.json` plano por uma variedade autenticada com o **HMAC-SHA256** cujas vidas-chave são protegidas no armazém local DPAPI / LSA, impedindo que um malware volte a ser incorporado após alterar um script.
- [ ] **Contrato unificado V3**: `fortress.config.json` Esquema Relatável / Esquema de migração automática esticada entre versões sem perda de regras e segredos.

Critérios de saída **(3.0.0):** Nenhum processo auxiliar é executado como `SYSTEM` sem necessidade, zero scripts não assinados em tarefas agendadas do Windows, paridade funcional verificada no Ubuntu / Debian / OpenWrit e migração automática testada do `2.x`.

---

## 3.5.0 - Anonimato de DNS redistribuído, ODOH e criptografia pós-quantum (menor)

Elimina o ponto de observação único de upstream e protege as sessões DoH de futuras capturas quânticas e decifrar.

- [ ] **Compartilhamento Multideterminista Multi-Resolução**: Aposentar cada domínio de forma consistente usando HMAC com sal para um conjunto rotativo de agentes de resolução em jurisdições independentes (Quad9, Mullvad, DNS.SB, Wikimedia, AdGuard e LibreDNS) usando circuitos Tor discriminados por fornecedor para que**não tenha resolução** exclusiva para moldar todas as suas consultas.
- [ ] **Fechado DoH (OdoH - RFC 9230) acima de Tor**: Suporte `doh-tor-bridge.js` para criptografia HpKE de ponta a ponta para destino passando por um relé OdoH diferente (o relaxar vê o circuito Tor de saída, mas não os consulta) O alvo denota a consulta, mas não conhece o relé de entrada e seu circuito).
- [ ] Negociações **Pinning SPKI criptográfica + TLS pós-quantum (`X25519MLKEM768`)**:
  - Preenchendo as impressões SPKI SHA-256 (primário + backup) de cada DoH / ODOH upstream para neutralizar CAs e nós com mau funcionamento.
  - Requer intercâmbio híbrido pós-quantum assim que a versão Node / OpenSSL o suporta para derrotar o modelo *"harvel now, descriptografar mais tarde"*.
- [ ] Proteção de ligação **na ponte de cache DoH + com uma predefinição com** Jitter:
  - Analisar todas as respostas binárias ao `doh-tor-bridge.js` sob o perfil `tor` e excluir fotos privadas (`RFC1918`, `127.0.0.0/8`, `169.254.0.0/16`, `::1`, `fc00::/7`) retornou aos domínios públicos.
  - Adicione a camada de cache leve suavizada na ponte para evitar a filtragem para a resolução upstream da cadência TTL exata da cache otimista.
- [ ] **Realist DNS DIY de 2a geração**: modelos de atividade por intervalo de tempo (Night Rest vs. Fazendas do dia), sequências correlacionadas (site web *+ real CDN +* subresources) e semente criptográfica de máquina persistente para remover impressões compartilhadas pelos usuários do forte.

Critérios de saída **(3.5.0):** Unit Test RFC 9230 (OdoH) + SPKI firing negativo (rejeição de atestado alterada), anti-reeling verificado na ponte DoH e multi- fornecedor sem ponto de confiança único.

---

## 4.0.0 - Isolamento da rede por Kernel (WFP), hora segura e antiforense (maior)

Proteja todo o plano de rede em torno do DNS dentro do kernel do Windows e remova vazamentos secundários e canais de pista forense.

- [ ] **Killswitch nativo do Kernel Windows Filtering Platform (WFP)**:
  - Núcleo opcional e reversível / módulo WFP com política **`default-deny` Aposentar**: bloqueia todo o tráfego fora de loopback, mas `tor.exe` (ou `Unbound` explícito `privacy`), loopback porta `53` e uma lista rigorosa de aplicações assinadas ou autorizadas.
  - Ele impede navegadores, telemetria ou malware de usar fotos literais, proxy incorporado ou DoH em portas não padrão sem passar pelo túnel autorizado.
- [ ] **Horas desconhecidas (`sdwdate` / NTS acima de Tor)**:
  - Aposentar consultas claras com `time.windows.com` e sincronizar o relógio (crítico para Tor e TLS / DNSSEC) usando meio `Date` HTTPS cabeçalho de criptografia com circuitos independentes Tor ou usando **NTS (Network Time Security)** por rota autorizada.
- [ ] Remoção de som de rede **(`NCSI`) e aperto antifornético completo**:
  - Passe **Windows NCSI** (`msftconnecttest.com` / `dns.msftncsi.com`) para verificador passivo ou local para que o Windows não filtre todas as conexões Wi-Fi / cabo antes de carregar o navegador.
  - Desativar hibernação (`powercfg /hibernate off` - > remove `hiberfil.sys` onde a memória com consulta é transformada em RAM), ativar `ClearPageFileAtShutdown = 1`, criptografia BitLocker verificada com protetor TPM + pIN e verificar a randomização **Mac por rede Wi-Fi** em Suite.
- [ ] **Granular Control WebRTC / QUIC / HTTp3 e opcional local TLS**:
  - O atalho STUN / TURN e o QUIC UDP / 443 podem ser configurados pelo navegador / processo sem quebrar chamadas de vídeo autorizadas, bem como o endpoint DNS-upper-TLS (`853`) / DNS-upper HTTPS (`443`) com CA local opcional para aplicativos móveis ou navegadores LAN.

Critérios de saída **(4.0.0): Captura** de pacotes em adaptador físico (`pcap` / Network Monitor) mostrando zero DNS claro, NTP e NCSI outpits com PAM ativo. auditoria anti-fornética sem vazamento de `hiberfil.sys` e RAM no disco.

---

## 5.0.0 - Fortaleza Autónoma Máxima: Arti (Ruste), Vanguardas e Passagem Hyper-V

Produção arquitetônica destinada a resistir até mesmo compromissos no espaço de usuário do sistema host com segurança de memória, compartimentação física/virtual e total autonomia livre de nuvem.

- [ ] **Motor de ensaio moderno em Rust (`Arti`) + proteção `vanguards`**:
  - Migração modular de `tor.exe` (C) para **Arti** (implementação oficial no Rust memory-safe do Projeto Tor) com isolamento nativo de circuitos de fluxo / aplicação e proteção da camada `vanguards` contra monitoramento e ataques temporários de Sybil.
- [ ] **Passagem Compartimentalizada Hyper- V / WSL2 Estilo Whonix (`Fortress-Gateway VM`)**:
  - Exibição automática de um remo Linux dedicado com Tor / Arti + `nftables` + AdGuard Home e DoH / ponte OdoH.
  - A máquina de trabalho Windows só se conecta a um interruptor virtual interno sem porta de ligação direta ao roteador físico: Embora um atacante ou navegador comprometido perca as regras locais no Windows, o **fisicamente não tem um caminho de Internet fora do gateway VM Tor**.
- [ ] Perfil **apenas para RAM amnésica (`Amnesic Profile`)**:
  - Capacidade de iniciar todos os componentes de estado (cachés, `checked_domains`, `ai_quarantine`, configuração viva, logs de efêmero) em um volume de RAM criptografado temporário com texturas **zero em SSD / NVMe** e destruição criptográfica de chaves efêmeras ao desligar o computador.
- [ ] **Isolation eBPF / LSM no Linux e local A Rye (Zero- Nuvem)**:
  - Em Linux, filtro `eBPF` por *cgroup / UID* impedindo dNS / DoH / ICMP de exfiltração secreta mesmo para binários manipulados.
  - Motor de detecção de faróis DGA e C2 baseado em inferência local quantificada (ONNX / Olama loopback, < 300 MB RAM) e relação entropia / n-gramas sem enviar quaisquer metadados ou hashes fora da máquina.
- [ ] **Integral Certificação v5.0 (60 + verificações e auditoria independente)**:
  - Suíte de monitoramento completo ao vivo cobrindo isolamento Hyper-V, políticas do PAM no kernel, Arti / vangardes, OdoH, SPKI pinning, rotação MAC, tempo anônimo, disco e integridade HMAC-AllSigned.

Critérios de saída **(5.0.0): Demonstração de resistência de bypass redutível**a partir de processos de usuário não privilegiados e de navegador dedicado em compartimentos Hyper-V + WFP cero-disc de memória em modo amnésico testado; 0 descartes claros e dependências necessárias na nuvem Suite**60 / 60** verde com Windows e Linux.

---

## Ideias avaliadas e rejeitadas (ou listadas por projecto)

- **Para bloquear QUIC (`443/UDP`) globalmente sem distinção de processo / IP**: Degrade YouTube, HTTP / 3 e chamadas de vídeo legítimas. Em `2.2.x` Nós bloqueiamos**`443/UDP` apenas para fotos DoH informações públicas** e `853/UDP` (DOQ) selecionar monitoramento por aplicação chega a `4.0.0`.
- **VPN comercial dupla em Tor sem compartimentos**: adiciona latência e superfície de confiança central sem melhorar o anonimato ao circuito Tor de 3 folhas.
- **Handle DLL protegido contra sistema (`ServiceDll` / `ipnathlp.dll.disabled`)**: Ele viola os princípios do [SECURITY.md](../SECURITY.pt.md) e leva a quebras após a atualização do Windows. A arbitragem da porta `53` é realizada exclusivamente através da configuração nativa (`IcsDnsEnabled = 0`) ou da compartimentação PAM / Hyper-V.
