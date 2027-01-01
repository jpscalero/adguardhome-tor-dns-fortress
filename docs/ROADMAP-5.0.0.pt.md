# 🗺️ Roadmap Mestre e Pesquisa Profunda: Fortaleza DNS + XDR (`v3.0.0 → v5.0.0`)

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Princípio norteador:** nenhuma versão avança por estética ou promessas vazias. Cada marco só é entregue quando seus critérios de saída possuem verificação automatizada em CI, testes de regressão e validação real ao vivo (`scripts/test_fortress.ps1`), sem prometer garantias falsas fora de [docs/LIMITS.pt.md](LIMITS.pt.md).

## Estado Atual Entregue (`v3.0.0` sobre a evolução `2.2.10 → 2.3.0 → 3.0.0`)

Sobre a base endurecida herdada de `2.2.10` e `2.3.0`, a release **`v3.0.0`** consolida uma arquitetura unificada de 6 camadas já operacional e verificada em produção:

- **Núcleo DNS, Tor, Unbound e Antivazamentos:** AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 h RAM, PSL real), ponte `doh-tor-bridge.js` (*EDNS0 Padding* 128 B RFC 8467, `IsolateSOCKSAuth`, rotação reativa), **Unbound recursivo** (`privacy`, anti-rebinding), failsafe *fail-closed* por padrão, Watchdog v3.1 escalonado, `ControlPort` com `CookieAuthentication 1`, DPAPI em `.env` e purga automática de ACEs residuais (`S-1-5-21-...`).
- **AI DNS Sentinel + Fortress XDR Local v4.5.2:** 18 sinais DNS locais (`ai_dns_features.js`, baseline, allowlist), API loopback `127.0.0.1:18443` com Bearer 256-bit, **4 modelos ONNX**, **400 regras Sigma**, **YARA lazy**, **Sysmon nativo `wevtapi.dll`**, **JA4 em streaming (`tshark`)**, **DNS Bypass (Sysmon 3 vs 22 + cache `Dnscache`)**, **Memscan RWX HVCI**, **Grafo Temporal anti-FP** e **LLM 8B sob demanda** (`Foundation-Sec-8B` + **Advogado do Diabo**, limpeza de órfãos e **0 MiB VRAM em repouso**).
- **Snort 2.9.20 Win64 IDS ampliado para 76 regras:** detecção passiva Npcap coexistindo com WinDivert cobrindo vazamentos DNS/DoT/DoQ/DoH, DNS tunneling, vazamento `.onion`, C2 moderno (Cobalt Strike/Sliver/IRC), movimentação lateral (WinRM/WMI/SMB/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`), notificações `ntfy` DPAPI via Tor fail-closed e alimentação direta para o XDR.
- **Qualidade e Supply Chain:** **174 testes automatizados** (`140` guard + `11` IA + `3` admin + `20` XDR pytest), CI 7/7 em Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, `gitleaks` sobre histórico completo, documentação em 12 idiomas e SLSA Provenance nas Releases.

---

## Arquitetura Evolutiva (`v3.0.0 → v5.0.0`)

```mermaid
flowchart LR
    V30["v3.0.0 Atual<br/>DNS+Tor+Unbound<br/>XDR v4.5.2 + Snort 76"] --> V31["v3.1.0<br/>GNN ONNX + 4 QLoRA<br/>Snort-XDR + SMHNR + Painel"]
    V31 --> V35["v3.5.0<br/>Sharding Multi-DoH<br/>ODoH + SPKI + PQ + ECH"]
    V35 --> V40["v4.0.0<br/>WFP Killswitch + Snort 3<br/>Suricata JA4 + Antiforense"]
    V40 --> V45["v4.5.0<br/>AllSigned + HMAC-DPAPI<br/>SBOM + Fuzzing + Linux/VLAN"]
    V45 --> V50["v5.0.0<br/>Arti Rust + Vanguards<br/>Hyper-V Whonix + SOC Local"]
```

---

## Mapa de Milestones e 28 RFC Issues no GitHub

Todos os eixos de pesquisa aprofundada estão registrados como **28 Issues RFC (`#6`–`#33`)** agrupados em **5 Milestones** e sincronizáveis com o GitHub Projects v2 por meio de `tools/sync-github-project.ps1`:

| Milestone | Foco principal | Issues RFC incluídos |
| :--- | :--- | :--- |
| **`v3.1.0`** | IA/XDR Next-Gen, Pipeline Snort↔XDR, SMHNR e Observabilidade Loopback | `#6`–`#9`, `#16`–`#17`, `#20`, `#23`–`#24`, `#32` |
| **`v3.5.0`** | Anonimato DNS Distribuído, ODoH RFC 9230, Pós-Quântico e ECH | `#12`–`#15`, `#18`–`#19` |
| **`v4.0.0`** | Killswitch WFP no Kernel, Snort 3 / Suricata 7–8 JA4 e Antiforense | `#21`–`#22`, `#25`, `#27` |
| **`v4.5.0`** | Privilégios Mínimos (`AllSigned` / `NT SERVICE`), Supply Chain SLSA/SBOM e Linux/VLAN | `#29`–`#31`, `#33` |
| **`v5.0.0`** | Arti Rust + Vanguards, Hyper-V Whonix, Modo Amnésico, ETW-TI e Autorresposta | `#10`–`#11`, `#26`, `#28` |

---

## 1. Trilha IA, Machine Learning e Fortress XDR Local (`area:ai-xdr`)

- [ ] **(`#6` · v3.1.0) Graph Neural Network (GraphSAGE ONNX) sobre o Grafo Temporal:** pontuar subgrafos heterogêneos `Process -> Domain -> IP -> ASN -> JA4 -> Registry` em CPU (< 8 ms, < 15 MB) para detectar campanhas lentas e DGAs coordenados antes da weaponização.
- [ ] **(`#7` · v3.1.0) Compilação e assinatura de 4 adaptadores QLoRA GGUF reais:** `lora-dns-net`, `lora-win-dfir`, `lora-malware-re` e `lora-devil-advocate` ativáveis a quente via `POST /lora-adapters` com 0 MiB VRAM em repouso e determinismo JSON >= 99%.
- [ ] **(`#8` · v3.1.0) Treinamento Adversarial e Calibração Conformal:** endurecer os 4 ONNX contra DGAs de dicionário/Markov adversariais e escalar ao LLM unicamente na faixa de incerteza calibrada (ECE < 0.03).
- [ ] **(`#9` · v3.1.0) Active Learning em Circuito Fechado + RAG Híbrido (BM25 + Embeddings ONNX):** aproveitar a triagem humana (`ai-fortress-triage.ps1`) com sal HMAC e busca semântica local em `rag.db` (< 15 ms).
- [ ] **(`#10` · v5.0.0) Correlação ETW-TI / AMSI e Detecção de Injeção Evasiva:** detectar memória `MEM_PRIVATE` RX sem respaldo em disco (*Sleep Mask*), verificação somente leitura de `ntdll.dll` e eventos Sysmon ID 7 sem quebrar o HVCI.
- [ ] **(`#11` · v5.0.0) Motor de Autorresposta Gradual Reversível (`XDR_RESPONSE_LEVEL=0..3`):** quarentena DNS temporária no AdGuard, bloqueio IP WFP e suspensão reversível com lista branca inviolável de processos críticos e botão `xdr-unblock-all`.

---

## 2. Trilha Segurança e Privacidade do Servidor DNS (`area:dns-privacy`)

- [ ] **(`#16` · v3.1.0) Fechamento SMHNR, Devolução DNS e Vigilância Event Log 4946–4948:** fixar `DisableSmartNameResolution=1`, `UseDomainNameDevolution=0` (reversível com `-Undo`) e reparar manipulações de `hosts`, Proxy/PAC ou Firewall em < 5 s.
- [ ] **(`#17` · v3.1.0) Modo Temporário para Portais Cativos (`captive-portal.ps1`):** abertura controlada rumo ao gateway DHCP com temporizador rígido obrigatório de fechamento automático e limpeza de caches/sockets.
- [ ] **(`#12` · v3.5.0) Sharding Determinístico Multirresolvedor (HMAC + Circuitos Tor Disjuntos):** distribuir domínios `eTLD+1` entre Quad9, Mullvad, DNS.SB, Wikimedia e LibreDNS sobre circuitos Tor independentes para eliminar o ponto único de observação.
- [ ] **(`#13` · v3.5.0) Oblivious DoH (ODoH — RFC 9230) e Avaliação de ODoQ sobre Tor:** criptografia HPKE separando Relay e Target + padding adaptativo contra *Website Fingerprinting*.
- [ ] **(`#14` · v3.5.0) Pinning SPKI + Negociação TLS Pós-Quântica (`X25519MLKEM768` / RFC 10024):** rejeição fail-closed diante de certificados de CA não fixados e troca híbrida ML-KEM-768 contra *"harvest now, decrypt later"*.
- [ ] **(`#15` · v3.5.0) Anti-Rebinding DNS e Cache Suavizado em `doh-tor-bridge.js`:** impedir respostas binárias com IPs privados para domínios públicos no perfil `tor` e suavizar a cadência de TTL.
- [ ] **(`#18` · v3.5.0) Encrypted Client Hello (ECH) Ponta a Ponta e Lista Dinâmica DoH/DoQ:** repasse integral de registros `HTTPS/SVCB` e atualização verificada dos IPs DoH bloqueados IPv4/IPv6.
- [ ] **(`#19` · v3.5.0) Tráfego Chamariz DNS de 2.ª Geração:** sessões correlacionadas web + CDN, perfil circadiano dia/noite e semente CSPRNG única por host.

---

## 3. Trilha Snort IDS e NIDS de Nova Geração (`area:snort-ids`)

- [ ] **(`#20` · v3.1.0) Expansão de Regras + Suíte PCAP Offline em CI:** perfis (`strict`/`balanced`/`soc-hunt`), detecção de spoofing ARP/DHCP e verificação de disparo 100% automatizada com PCAPs de teste sem tocar na rede.
- [ ] **(`#23` · v3.1.0) Pipeline Bidirecional Snort ↔ Fortress XDR ↔ AdGuard:** atribuir cada alerta `alert.ids` ao seu `PID` + processo + histórico DNS via Sysmon ID 3 e anexar o veredicto XDR nas notificações `ntfy`.
- [ ] **(`#24` · v3.1.0) Atualizador de Regras Comunitárias (ET Open / Community) via Tor:** download verificado via SOCKS5, validação obrigatória `snort.exe -T` em cópia temporária e rollback automático diante de anomalias.
- [ ] **(`#21` · v4.0.0) Migração/Coexistência com Snort 3 (Win64 Npcap):** motor multithread, inspetores modernos DNS/TLS, scripting Lua e saída `alert_json` direta para o XDR.
- [ ] **(`#22` · v4.0.0) Suricata 7/8 (Linux / Gateway / Hyper-V) com JA4 Nativo e EVE JSON → XDR:** captura `AF_PACKET`, `ja4-fingerprints: yes`, regras TLS sem SNI e conector `xdr_suricata_eve.py`.

---

## 4. Trilha Kernel, Antiforense e Compartimentação Máxima (`area:kernel-hardening`)

- [ ] **(`#25` · v4.0.0) Killswitch Nativo em Kernel Windows Filtering Platform (WFP `default-deny`):** subcamada reversível autorizando somente loopback `:53`/`:18443`, `tor.exe`/`unbound.exe` e allowlist assinada de processos.
- [ ] **(`#27` · v4.0.0) Hora Anônima (NTS / `sdwdate` sobre Tor), NCSI Passivo e Antiforense:** eliminar NTP em texto claro (`time.windows.com`) e sondas NCSI, desativar `hiberfil.sys`, ativar `ClearPageFileAtShutdown` e auditar aleatorização de MAC Wi-Fi.
- [ ] **(`#26` · v5.0.0) Motor Tor em Rust (`Arti` 2.x) + `Vanguards` Nativo + Criptografia CGO:** backend memory-safe `-TorEngine arti` com proteção nativa contra descoberta de Entry Guards.
- [ ] **(`#28` · v5.0.0) Gateway Compartimentado Hyper-V estilo Whonix + Perfil Amnésico RAM-Only:** micro-VM gateway isolada sem rota física direta a partir do Windows e volume RAM criptografado com zero gravações em SSD/NVMe.

---

## 5. Trilha Supply Chain, Privilégios Mínimos e Observabilidade (`area:supply-chain`, `area:observability`)

- [ ] **(`#32` · v3.1.0) Dashboard Web Local Zero-Telemetry (`127.0.0.1`) + Prometheus + `fortress-status.ps1`:** console visual unificado autenticado via Bearer (latências DNS/Tor, ONNX/LLM/VRAM, grafo Kill-Chain e alertas Snort) com 0 conexões externas.
- [ ] **(`#29` · v4.5.0) Contas Virtuais `NT SERVICE`, Scripts `AllSigned` (TPM/DPAPI) e Manifesto HMAC-SHA256:** eliminar `-ExecutionPolicy Bypass` de tarefas agendadas e blindar o manifesto contra regeneração maliciosa.
- [ ] **(`#30` · v4.5.0) Verificação GPG Tor + Node SHASUMS + SBOM CycloneDX + Builds Reproduzíveis + OpenSSF Scorecard ≥ 9.0:** empacotamento determinístico bit a bit com atestação SLSA e SBOM anexado em cada Release.
- [ ] **(`#31` · v4.5.0) Fuzzing Contínuo (DNS / SOCKS5 / XDR API) e CI End-to-End em Windows Sandbox (`.wsb`):** 10.000+ pacotes malformados e ciclo limpo instalar → verificar → desinstalar.
- [ ] **(`#33` · v4.5.0) Paridade Nativa Linux (`systemd` Hardened + eBPF/LSM) e Gateway OpenWrt/VLAN:** captura transparente `DNAT :53` por VLAN (Principal, Convidados, IoT/Smart TV) e isolamento por `cgroup`/`UID`.

---

## Decisões Descartadas ou Delimitadas por Projeto

- **Bloqueio global cego de QUIC `443/UDP`:** quebra HTTP/3 e videochamadas legítimas; bloqueia-se apenas `443/UDP` para IPs DoH públicos conhecidos e `853/UDP` (DoQ), deixando o controle granular por processo para o WFP (`#25`).
- **Dupla VPN comercial sobre Tor sem compartimentação:** adiciona um terceiro centralizado e latência sem superar o circuito Tor de 3 saltos + Sharding/ODoH.
- **Manipulação de DLLs assinadas do Windows (`ServiceDll` / `ipnathlp.dll.disabled`):** descartado permanentemente por segurança e estabilidade após o Windows Update.
