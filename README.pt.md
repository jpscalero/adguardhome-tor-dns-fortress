# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Versão atual: 3.0.0** — Plataforma unificada de **Privacidade DNS, Evasão Anticensura, IA/XDR 100% Local e NIDS Perimetral** para Windows 11/10 (com perfil Linux/Docker): AdGuard Home + Tor SOCKS5/DNSPort + Unbound Recursivo + GoodbyeDPI + **AI DNS Sentinel (18 sinais + baseline + feedback)** + **Fortress XDR Local v4.5.2 (4 modelos ONNX + LLM 8B sob demanda + Sysmon nativo `wevtapi.dll` + JA4 streaming + DNS Bypass + Memscan HVCI + Grafo Kill-Chain)** + **Snort IDS (76 regras)** + Self-Healing Watchdog v3.1. **174 testes automatizados** (`140` guard + `11` IA + `3` admin + `20` pytest XDR) e **29/29 verificações ao vivo**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.pt.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.pt.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Regras%20Locais-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.pt.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

> [!TIP]
> 🔰 **Primeira vez aqui?** Siga o **[Guia de instalação fácil](docs/INSTALACION-FACIL.pt.md)** ou dê um duplo clique em [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): baixa AdGuard Home, Tor Expert Bundle e GoodbyeDPI verificando SHA-256 e Authenticode, cria seu usuário do painel sem expor senhas na CLI e deixa toda a fortaleza operacional em uma única etapa.

> [!IMPORTANT]
> **Duas releases compatíveis para o Snort IDS:** o núcleo DNS + XDR é publicado aqui; o **Snort IDS** também dispõe de repositório próprio ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) para implantações autônomas. Neste repositório, o Snort fica integrado com **76 regras verificadas**, notificações `ntfy` criptografadas com DPAPI via Tor e correlação direta com o **Fortress XDR**.

---

## 🏛️ Arquitetura de 6 Camadas (v3.0.0)

> 📖 Projeto formal, invariantes fail-closed e fluxos completos em [docs/ARCHITECTURE.pt.md](docs/ARCHITECTURE.pt.md) e na [Wiki Oficial](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

```mermaid
flowchart TD
    subgraph Host ["💻 Estação Windows 11 / 10 (Zero-Leak Loopback)"]
        Apps["🌐 Navegadores + Aplicações<br/>(DoH nativo/WebRTC desativados)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>Ruído CSPRNG + Jitter"]
        Apps -->|UDP/TCP 53 0ms cache| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 Camada IA DNS + Fortress XDR v4.5.2 (100% Local)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 features · Baseline · Feedback HMAC"]
            XDR["🧬 Fortress XDR API (127.0.0.1:18443)<br/>4 ONNX (DGA/Tunnel/PE/Behavior) · 400 Sigma · YARA lazy"]
            Sensors["📡 Sensores Nativos ao Vivo<br/>Sysmon wevtapi.dll · JA4 tshark streaming<br/>DNS Bypass (ID 3 vs 22) · Memscan RWX HVCI"]
            Graph["🕸️ Grafo Temporal + LLM 8B Sob Demanda<br/>Foundation-Sec-8B + Advogado do Diabo (0 MiB VRAM repouso)"]
            Sentinel <-->|Bearer Token| XDR
            Sensors --> XDR
            XDR --> Graph
        end

        subgraph Ops_Layer ["🐕 Resiliência e NIDS Perimetral"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Analisador 1 min + Guardião 10 min"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 regras)<br/>DoH Bypass · Tunneling · C2 · Lateral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Supervisiona e Repara| AGH
        Watchdog -.->|Supervisiona e Repara| Snort
    end

    subgraph Transport ["🧅 Anonimato e Evasão DPI"]
        Bridge["🔌 Ponte DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Unbound Recursivo (127.0.0.1:5335)<br/>Perfil privacy · QNAME Min · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Segmentação TCP · Ofuscação SNI"]
    end

    subgraph External ["🌍 Internet / Rede Tor"]
        Resolvers["🔒 Quad9 Principal + Cloudflare Backup (DoH)<br/>+ Root DNSSEC (perfil privacy)"]
        Onion["🧅 Serviços Ocultos .onion"]
    end

    AGH -->|Perfil tor| Bridge
    AGH -->|Perfil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Notificações DPAPI via Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

---

## ✨ Pilares Técnicos da v3.0.0

| Camada | Componentes | Garantias verificadas |
| :--- | :--- | :--- |
| **🧅 Plano DNS Blindado** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 perfis (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), rotação `IsolateSOCKSAuth`, `CookieAuthentication 1`, bloqueio WFP de DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IPs DoH `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 sinais locais (DGA, phishing/homoglifos, tunneling TXT/NXDOMAIN, Fast-Flux, beaconing), cache HMAC com sal, allowlist respeitada na triagem, redação estrita fora de `AI_MODE=full` e quarentena atômica com rollback. |
| **🧬 Fortress XDR Local v4.5.2** | `fortress-xdr/src/*.py`, `sysmon-fortress.xml` | API loopback `127.0.0.1:18443` com Bearer 256-bit, **4 motores ONNX**, **400 regras Sigma**, **YARA lazy** (TTL 120 s), leitor **Sysmon nativo `wevtapi.dll`** (zero subprocessos PowerShell), **JA4 streaming** (`tshark`), detector **DNS Bypass** (Sysmon 3 vs 22 + cache `Dnscache`), **Memscan RWX** compatível com HVCI, **Grafo Temporal** anti-FP e **LLM 8B sob demanda** com consenso **Advogado do Diabo**, limpeza automática de órfãos e **0 MiB VRAM em repouso**. |
| **🔎 Snort IDS Perimetral** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 regras locais ASCII** validadas com `snort -T` (DoH bypass TCP/UDP/SNI, DNS tunneling, vazamentos `.onion`, C2 Cobalt Strike/Sliver/IRC, movimentação lateral WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` antiruído, ACL por escopos e notificações `ntfy` DPAPI via Tor fail-closed. |
| **🐕 Autorreparação e Hardening** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Watchdog v3.1 escalonado, failsafe fail-closed por padrão, analisador a cada 60 s, arbitragem segura da porta 53 (`IcsDnsEnabled=0`), remoção automática de ACEs residuais (`S-1-5-21-...`), desativação de LLMNR/NetBIOS/WPAD/SMBv1, manifesto SHA-256 + Authenticode e perfis por edição do Windows. |
| **🔬 Qualidade, CI e Supply Chain** | `.github/workflows/*.yml`, `tests/`, `tools/` | **174 testes automatizados**, CI 7/7 (Windows PS 5.1 + Ubuntu Node + Config + Release Archive + `gitleaks` histórico completo + Docs/12 idiomas/Mermaid/links), **CodeQL v4 (JavaScript + Python)** e Releases com **SLSA Build Provenance**. |

---

## 🚀 Implantação Rápida (Windows 11 / 10)

### Opção A — Instalação automática com 1 duplo clique (recomendada)

1. Baixe o pacote verificado em [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (ou `git clone`).
2. Descompacte e dê um duplo clique em [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd).
3. O assistente baixa os componentes verificando **SHA-256 + Authenticode**, configura o AdGuard Home via API sem expor senhas na CLI (`PANEL-CREDENCIALES.txt` já nasce com ACL restrita), implanta a fortaleza e pergunta se você deseja integrar o Snort IDS.

### Opção B — Implantação avançada via PowerShell (Administrador)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. Fortaleza DNS (perfis: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Opcional) Resolvedor recursivo próprio Unbound (perfil privacy)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Opcional) Snort IDS passivo (76 regras + ntfy DPAPI via Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Opcional) Fortress XDR Local (Sysmon + ONNX + JA4 + API 18443)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Para Linux (Docker endurecido `read_only` + `nftables` antivazamento IPv4/IPv6): consulte [docs/LINUX.pt.md](docs/LINUX.pt.md).

---

## 🧬 Fortress XDR Local (v4.5.2)

O diretório [`fortress-xdr/`](fortress-xdr/README.txt) inclui o código-fonte completo do motor XDR local sem dependências de nuvem (os modelos binários `.onnx`/`.gguf` e bancos SQLite são treinados ou baixados localmente em `C:\FortressXDR\` pelos scripts de `fortress-xdr/training/` e `xdr_intel_updater.py`, nunca enviados ao repositório):

- **Latência e recursos verificados em produção:** daemon com ~15–85 MB RAM em repouso, inferência ONNX < 10 ms em CPU, **0 MiB VRAM em repouso** (o LLM `Foundation-Sec-8B` carrega somente sob demanda quando um evento supera `LLM_MIN_CPU_SCORE` ou dispara uma Kill Chain, e descarrega automaticamente após 60 s de inatividade com limpeza de processos órfãos).
- **Red Team verificado (LLM real):** `0/520` falsos positivos, `98,64%` de detecção DGA (`100%` dicionário), `100%` DNS tunneling, `100%` phishing, `100%` DNS Bypass, `20/20` Kill Chains e `20/20` consenso com Advogado do Diabo.
- **Modo seguro por padrão (`DRY_RUN=1`):** audita, correlaciona e gera alertas e incidentes sem bloquear processos críticos nem interromper a conectividade DNS.
- **Integridade fail-closed:** `xdr_integrity.py` verifica o SHA-256 de cada modelo `.onnx` e `.gguf` contra o manifesto antes de carregá-los.

---

## 🔎 Snort 2.9.20 Win64 IDS (76 Regras Locais)

Integração passiva via **Npcap** coexistindo com `WinDivert` (GoodbyeDPI) sem tocar na porta `53`. Na `v3.0.0`, o conjunto de [`config/local.rules`](config/local.rules) cresce de **56 para 76 regras verificadas** com `snort -T`:

- **Antivazamento DNS/DoT/DoQ/DoH (`1000050`–`1000051`, `1000080`, `1000113`–`1000120`):** detecta vazamentos UDP/TCP `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **DoH direto TCP/UDP `443`** para Cloudflare/Google/Quad9/OpenDNS, SNI DoH público, consultas DNS UDP superdimensionadas (`dsize:>200`, tunneling) e vazamento `.onion` fora do Tor.
- **C2, Backdoors e Movimentação Lateral (`1000020`–`1000040`, `1000090`–`1000104`, `1000121`–`1000127`):** varreduras Nmap (SYN/FIN/XMAS/NULL/Payload), força bruta SSH/RDP/SMB, portas C2 clássicas e modernas (`1337, 4444, 4443, 50050, 50051, 8444, 9999, 31337`), IRC C2 (`NICK/JOIN/PRIVMSG`), WinRM (`5985/5986`), WMI/RPC (`135`) e Kerberos/LDAP (`88/389/636`).
- **LOLBins, Downloads Perigosos e LAN (`1000060`–`1000072`, `1000105`–`1000112`, `1000128`–`1000133`):** mDNS/LLMNR/NBT-NS, ataques WPAD (`/wpad.dat`), User-Agents `curl`/`wget`/`PowerShell`/`CertUtil`/`BITS`/`python-requests`/`Go-http-client`, downloads HTTP `.exe`/`.ps1`/`.bat`/`.dll`/`.msi`/`.hta`/`.vbs` e rajadas NTP (`:123`).

Detalhes completos, gerenciador interativo (`GESTOR_SNORT.cmd`), validação (`COMPROBAR_SNORT.cmd`) e reversão (`revert_snort.ps1`) em [SNORT_WINDOWS_INTEGRATION.pt.md](SNORT_WINDOWS_INTEGRATION.pt.md).

---

## 🪟 Compatibilidade por Edição do Windows e Rede

| Edição | Perfil aplicado | Cobertura automática |
| :--- | :--- | :--- |
| **Home** | Básico | Núcleo DNS/Tor/Unbound/firewall/failsafe/watchdog/analisador |
| **Pro** | Avançado | Tudo do Home + logs de firewall/DNS Client, auditoria Defender (ASR/NP/CFA), App Control, BitLocker e Hyper-V/Sandbox |
| **Education** | Educação | Tudo do Pro + AppLocker, Credential Guard e Application Guard (leitura) |
| **Enterprise** | Empresa | Tudo do Education + relatório consolidado `edition-hardening.report.json` |

Funciona por **Ethernet, Wi-Fi e adaptadores virtuais**: todos os adaptadores não-loopback com IP fixam IPv4 `127.0.0.1` (e `::1` quando a pilha IPv6 está ativa). Consulte [docs/EDICIONES-WINDOWS.pt.md](docs/EDICIONES-WINDOWS.pt.md) e [docs/DNS-ALL-INTERFACES-2026-11-28.pt.md](docs/DNS-ALL-INTERFACES-2026-11-28.pt.md).

---

## 🧪 Verificação, Diagnóstico e Suíte de Testes

```powershell
# Diagnóstico integral ao vivo (29 verificações, autoelevação UAC)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Diagnóstico do Snort IDS e gerenciador de 12 opções
.\COMPROBAR_SNORT.cmd
.\GESTOR_SNORT.cmd

# Analisador em tempo real (uma execução manual)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Suítes automatizadas do repositório (174 testes)
npm test                   # 140 testes de núcleo, ponte DoH, watchdog e regressões
npm run test:ai            # 11 testes IA DNS (features, baseline, feedback, guard)
npm run test:admin         # 3 testes elevados de ACL e health no Windows
npm run test:xdr           # 20 testes pytest do Fortress XDR v4.5.2
npm run lint:ps            # 71 scripts .ps1 com sintaxe válida e BOM UTF-8
npm run validate:config    # Invariantes YAML + privacidade + antivazamento
```

Testes negativos independentes (*Zero-Trust* contra `8.8.8.8`/`853`, `dnssec-failed.org`, saída real pelo Tor, `alert.ids` e integridade SHA-256) em [docs/VERIFICACION-CERO-CONFIANZA.pt.md](docs/VERIFICACION-CERO-CONFIANZA.pt.md).

---

## 🔒 Privacidade da Sentinela: `AI_MODE`

| Modo | O que sai da máquina | Motor principal | Uso recomendado |
| :--- | :--- | :--- | :--- |
| `off` | **Nada** | Heurísticas locais + 18 features | Privacidade absoluta sem XDR |
| `local` | **Nada** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Local (4 ONNX + 8B LLM)** | **Proteção máxima + zero nuvem** |
| `aggregate` *(padrão)* | Apenas hash HMAC com sal + métricas estatísticas | Heurísticas + XDR local se ativo | Uso diário equilibrado |
| `full` | Domínio completo (via Tor se `AI_USE_TOR=1`) | Análise profunda sob depuração | Apenas testes controlados |

---

## 🗺️ Roadmap Mestre e Pesquisa Profunda (`v3.1 → v5.0`)

A pesquisa aprofundada de evolução do projeto está organizada em **5 Milestones** e **28 RFC Issues técnicos (`#6`–`#33`)** no GitHub cobrindo 6 eixos:

- **IA e Fortress XDR (`area:ai-xdr`, `#6`–`#11`):** GNN GraphSAGE ONNX sobre o grafo temporal, 4 adaptadores QLoRA GGUF assinados, treinamento adversarial + Conformal Prediction, Active Learning + RAG vetorial local, detecção avançada de injeção (Sleep Mask / NTDLL) e autorresposta gradual reversível.
- **Servidor DNS e Criptografia (`area:dns-privacy`, `#12`–`#19`):** Sharding multi-DoH HMAC com circuitos Tor disjuntos, **ODoH (RFC 9230)** sobre Tor, pinning **SPKI + TLS Pós-Quântico `X25519MLKEM768` (RFC 10024)**, anti-rebinding na ponte DoH, fechamento SMHNR + monitoramento Event Log 4946–4948, Portal Cativo com encerramento rígido automático, ECH ponta a ponta e tráfego chamariz DNS de 2.ª geração.
- **Snort IDS e NIDS Next-Gen (`area:snort-ids`, `#20`–`#24`):** Bateria PCAP offline para as 76+ regras, **Snort 3 Win64 Npcap**, **Suricata 7/8 (Linux/Gateway) com JA4 nativo + EVE JSON → XDR**, correlação bidirecional Snort ↔ XDR ↔ AdGuard e atualizador de feeds comunitários via Tor com `snort -T` fail-closed.
- **Kernel, Antiforense e Compartimentação (`area:kernel-hardening`, `#25`–`#28`):** Killswitch WFP `default-deny`, motor **Arti (Rust) + Vanguards + CGO**, relógio anônimo NTS/`sdwdate` + NCSI passivo + sem `hiberfil.sys`, e gateway Hyper-V estilo Whonix + perfil amnésico RAM-only.
- **Supply Chain e Observabilidade (`area:supply-chain` / `area:observability`, `#29`–`#33`):** Contas `NT SERVICE`, PowerShell `AllSigned` + manifesto HMAC-DPAPI, SBOM CycloneDX + builds reproduzíveis + OpenSSF Scorecard ≥ 9.0, fuzzing contínuo DNS/SOCKS5/XDR, Dashboard Web loopback `127.0.0.1` + Prometheus e paridade Linux `systemd` + eBPF + OpenWrt VLAN.

Consulte todos os detalhes em [docs/ROADMAP-5.0.0.pt.md](docs/ROADMAP-5.0.0.pt.md), nos [Issues RFC](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) e na página da Wiki [Roadmap, Pesquisa e Projetos](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos). Para sincronizar o quadro GitHub Projects v2 com os 28 issues após autorizar `gh auth refresh -s project,read:project`, execute `tools/sync-github-project.ps1`.

---

## ⚠️ Riscos Conhecidos e Limitações Operacionais

1. **GoodbyeDPI (`WinDivert`) e anticheats/EDRs:** alguns anticheats em modo kernel (*Vanguard*, *EAC*, *BattlEye*) podem entrar em conflito com `WinDivert64.sys`; você pode parar o `GoodbyeDPI` sem perder o DNS via Tor nem o Fortress XDR.
2. **Latência fria no Tor:** o primeiro cache miss sobre 3 saltos leva `200–800 ms`; o cache otimista de 32 MB em RAM absorve repetições em **0 ms**.
3. **TLDs de alto risco:** `.zip`, `.mov`, `.country` etc. são bloqueados por padrão; adicione exceções pontuais (`@@||exemplo.zip^`) caso precise de algum deles.
4. **Redes universitárias, portais cativos e VPNs:** consulte [docs/TROUBLESHOOTING.pt.md](docs/TROUBLESHOOTING.pt.md) e o mapa de limites reais em [docs/LIMITS.pt.md](docs/LIMITS.pt.md).

---

## 📁 Estrutura do Repositório

```text
adguardhome-tor-dns-fortress/
├── config/                     # Modelos AdGuard, Tor, Unbound, Snort (76 regras), PSL e .env.example
├── scripts/                    # Instalador, ponte DoH/Tor, AI DNS Sentinel (5 módulos), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Motor XDR Local v4.5.2 (14 módulos Python, Sysmon XML, training ONNX/QLoRA, Red Team, 20 testes)
├── launchers/                  # Lançadores silenciosos .vbs sem busca insegura no PATH
├── extras/snort/               # Wrappers, regras sincronizadas e filtros event_filter (threshold.append)
├── tests/                      # 140 testes guard + 11 IA + 3 admin + fixtures PowerShell
├── tools/                      # Validadores CI (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Contêineres endurecidos Linux (read_only, cap_drop ALL, loopback only)
├── docs/                       # Arquitetura, Threat Model STRIDE, Roadmap v5.0, Limites, Guias (12 idiomas)
├── .github/                    # CI 7 jobs, CodeQL v4 (JS + Python), Release SLSA, modelos Issue/PR/RFC
├── INSTALAR-TODO.cmd           # Implantação 1-Click verificada por SHA-256 e Authenticode
├── COMPROBAR.cmd / DESINSTALAR.cmd / COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Wiki Oficial e Documentação (12 Idiomas)

Toda a documentação enciclopédica atualizada para a **v3.0.0** está na **[Wiki Oficial do GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

| Documento no Repo | Página na Wiki | Conteúdo |
| :--- | :--- | :--- |
| [docs/INSTALACION-FACIL.pt.md](docs/INSTALACION-FACIL.pt.md) | [Guia de Instalação 1-Click](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Implantação passo a passo para iniciantes e usuários avançados |
| [docs/ARCHITECTURE.pt.md](docs/ARCHITECTURE.pt.md) | [Arquitetura e Fluxo de Dados](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | Topologia de 6 camadas, perfis DNS, XDR e antimanipulação |
| [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Local e IA](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, LLM 8B, Sysmon nativo, JA4 streaming, DNS Bypass e Memscan |
| [SNORT_WINDOWS_INTEGRATION.pt.md](SNORT_WINDOWS_INTEGRATION.pt.md) | [Snort IDS Nativo Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 regras, Npcap + WinDivert, DPAPI/Tor `ntfy` e gerenciador |
| [docs/THREAT-MODEL.pt.md](docs/THREAT-MODEL.pt.md) | [Verificação Zero-Trust](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | Matriz STRIDE/LINDDUN, ativos e testes destrutivos |
| [docs/ROADMAP-5.0.0.pt.md](docs/ROADMAP-5.0.0.pt.md) | [Roadmap, Pesquisa e Projetos](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 28 RFC Issues (`#6`–`#33`) e 5 Milestones (`v3.1` → `v5.0`) |
| [docs/TROUBLESHOOTING.pt.md](docs/TROUBLESHOOTING.pt.md) | [Runbook e Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Recuperação, campus/VPN e diagnóstico forense |
| [docs/LIMITS.pt.md](docs/LIMITS.pt.md) | [Benchmarks e Desempenho](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | O que protege, o que fica fora de escopo e métricas reais |
| [docs/ANALYZER.pt.md](docs/ANALYZER.pt.md) | [Sentinela IA e Tráfego Chamariz](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | Analisador 1 min, entropia DGA, baseline e decoy |
| [docs/WINDOWS_PORT_53_FIX.pt.md](docs/WINDOWS_PORT_53_FIX.pt.md) | [Solução Porta 53 Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Neutralização reversível do `SharedAccess` / ICS |

---

## 🆘 Se Algo Falhar

1. **Sem Internet após uma alteração:** `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Verificar estado e reparos automáticos:** `Get-Content C:\AdGuardHome\data\analyzer-state.json`
3. **Verificar integridade do XDR local:** consultar `GET http://127.0.0.1:18443/v1/health` com o token Bearer de `C:\FortressXDR\config\api.token`.
4. **Reverter completamente:** `scripts\uninstall_fortress.ps1` (preserva dados salvo `-RemoveData`) e `revert_snort.ps1` para o Snort.

---

## 💚 Apoiar o Projeto e Licença

Projeto 100% código aberto sob a [Licença MIT](LICENSE). Se ele for útil para você, pode apoiá-lo diretamente em **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Autor:** [@jpscalero](https://github.com/jpscalero)
- **Políticas:** [CHANGELOG.pt.md](CHANGELOG.pt.md) · [AUDITORIA.pt.md](AUDITORIA.pt.md) · [SECURITY.pt.md](SECURITY.pt.md) · [CONTRIBUTING.pt.md](CONTRIBUTING.pt.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
