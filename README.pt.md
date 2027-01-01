# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Versão atual: 3.0.0** — Ordenado **do mais básico (3 cliques, sem saber informática) até o mais profundo** (Arquitetura de 6 camadas, Snort IDS 76 regras, Fortress XDR Local v4.5.2 com 4 ONNX + LLM 8B e Roadmap de 5 Projetos / 28 RFC Issues). **174 testes automatizados** e **29/29 verificações ao vivo**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.pt.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.pt.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Regras%20Locais-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.pt.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

---

## 🟢 Nível 1 — Básico: Comece em 3 Cliques (Sem Saber Informática)

### O que este projeto faz em palavras simples?
1. **Remove anúncios, rastreadores e páginas maliciosas** em todo o seu computador (navegadores e programas).
2. **Oculta da sua operadora de Internet quais sites você visita**, enviando as consultas DNS criptografadas pelo Tor sem deixar seus vídeos, jogos ou downloads lentos.
3. **Monitora e repara a si mesmo**, e você pode verificar ou desinstalar tudo a qualquer momento com um duplo clique.

### Instalação super simples (3 passos com mouse, zero comandos)

1. **Baixe o pacote:** acesse **[Releases (Última versão v3.0.0)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)** e clique em `fortress-v3.0.0.zip` (ou clique no botão verde **`Code` → `Download ZIP`** acima).
2. **Extraia a pasta:** clique com o botão direito no arquivo ZIP → **`Extrair tudo...`** → clique em **`Extrair`**.
3. **Dê um duplo clique em [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd):** quando o Windows perguntar se permite fazer alterações, clique em **`Sim`** e aguarde alguns minutos.

> [!TIP]
> **Nunca usou GitHub nem PowerShell?** Leia o **[Guia de Instalação Fácil passo a passo](docs/INSTALACION-FACIL.pt.md)** ou abra [`LEEME-PRIMERO.txt`](LEEME-PRIMERO.txt). O instalador baixa tudo de páginas oficiais verificando assinatura digital e SHA-256, cria seu painel em `http://127.0.0.1:3000` e salva sua senha com segurança em `C:\AdGuardHome\PANEL-CREDENCIALES.txt`. **Snort e Fortress XDR são opcionais** (se disser que não, tudo funciona igual).

### Seus 5 botões de 1 clique (sem console)

| Arquivo | O que faz com um duplo clique |
| :--- | :--- |
| **[`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)** | Instala e configura tudo automaticamente do zero |
| **[`COMPROBAR.cmd`](COMPROBAR.cmd)** | Verifica se a fortaleza está 100% ativa (**29/29 OK**) |
| **[`DESINSTALAR.cmd`](DESINSTALAR.cmd)** | Desfaz todas as alterações e deixa o Windows exatamente como estava |
| **[`COMPROBAR_SNORT.cmd`](COMPROBAR_SNORT.cmd)** | Verifica o detector de intrusos Snort IDS (apenas se você o ativou) |
| **[`GESTOR_SNORT.cmd`](GESTOR_SNORT.cmd)** | Abre um menu simples de 12 opções para gerenciar o Snort |

### Compatibilidade Windows e Rede (automática)

Funciona no **Windows 10 e Windows 11 (64 bits)** via **Wi-Fi ou cabo Ethernet**. O instalador detecta automaticamente sua edição do Windows e aplica apenas o que é compatível:

| Edição | Perfil aplicado | O que ativa automaticamente |
| :--- | :--- | :--- |
| **Home** | Básico | Núcleo completo DNS + Tor + Unbound + firewall + failsafe + watchdog + analisador |
| **Pro** | Avançado | Tudo do Home + log de firewall/DNS, auditoria Defender (ASR/NP/CFA), App Control, BitLocker e Hyper-V/Sandbox |
| **Education** | Educação | Tudo do Pro + AppLocker, Credential Guard e Application Guard (leitura) |
| **Enterprise** | Empresa | Tudo do Education + relatório consolidado `edition-hardening.report.json` |

Detalhes em [docs/EDICIONES-WINDOWS.pt.md](docs/EDICIONES-WINDOWS.pt.md) e [docs/DNS-ALL-INTERFACES-2026-11-28.pt.md](docs/DNS-ALL-INTERFACES-2026-11-28.pt.md).

### 🆘 E se algo falhar ou eu ficar sem Internet?
1. **Diagnóstico rápido:** execute `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`.
2. **Voltar atrás em 10 segundos:** dê um duplo clique em [`DESINSTALAR.cmd`](DESINSTALAR.cmd) (e `revert_snort.ps1` se ativou o Snort).
3. **Redes universitárias, hotéis ou VPN:** consulte [docs/TROUBLESHOOTING.pt.md](docs/TROUBLESHOOTING.pt.md) e [docs/LIMITS.pt.md](docs/LIMITS.pt.md).

---

## 🟡 Nível 2 — Intermediário: Perfis DNS, Privacidade e Verificação

### Implantação avançada via PowerShell (Administrador)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. Fortaleza DNS (perfis: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Opcional) Resolvedor recursivo próprio Unbound (perfil privacy, zero terceiros)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Opcional) Snort IDS passivo (76 regras + alertas DPAPI via Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Opcional) Fortress XDR Local (4 ONNX + LLM 8B sob demanda + Sysmon + JA4)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Para **Linux e Docker** endurecido (`read_only`, `cap_drop: ALL`, `nftables` IPv4/IPv6): consulte [docs/LINUX.pt.md](docs/LINUX.pt.md).

### Privacidade da Sentinela: `AI_MODE`

| Modo | O que sai da máquina | Motor principal | Uso recomendado |
| :--- | :--- | :--- | :--- |
| `off` | **Nada** | 18 sinais locais heurísticos | Máxima simplicidade sem XDR |
| `local` | **Nada** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Local (4 ONNX + 8B LLM)** | **Máxima proteção + zero nuvem** |
| `aggregate` *(padrão)* | Apenas hash HMAC com sal + métricas | Heurísticas + ponte local XDR se ativo | Uso diário equilibrado |
| `full` | Domínio completo (via Tor `AI_USE_TOR=1`) | Análise profunda em depuração | Apenas testes controlados |

### Verificação ao vivo e 174 testes automatizados

```powershell
# Diagnóstico integral ao vivo (29 verificações, autoelevação UAC)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Analisador em tempo real (uma passada manual; executa a cada minuto)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Suítes automatizadas do repositório (174 testes)
npm test                   # 140 testes de núcleo, ponte DoH, watchdog e regressões
npm run test:ai            # 11 testes IA DNS (18 features, baseline, feedback, guard)
npm run test:admin         # 3 testes elevados de ACL e health no Windows
npm run test:xdr           # 20 testes pytest do Fortress XDR v4.5.2
npm run lint:ps            # 71 scripts .ps1 com sintaxe válida e BOM UTF-8
npm run validate:config    # Invariantes YAML + privacidade + antivazamento
```

Testes negativos independentes (*Zero-Trust* contra `8.8.8.8`/`853`, `dnssec-failed.org`, saída Tor real, `alert.ids` e SHA-256) em [docs/VERIFICACION-CERO-CONFIANZA.pt.md](docs/VERIFICACION-CERO-CONFIANZA.pt.md).

---

## 🟠 Nível 3 — Avançado: Arquitetura de 6 Camadas e Snort IDS (76 Regras)

> 📖 Projeto formal, perfis DNS e invariantes fail-closed em [docs/ARCHITECTURE.pt.md](docs/ARCHITECTURE.pt.md) e na [Wiki Oficial](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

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

### Pilares Técnicos Verificados

| Camada | Componentes | Garantias verificadas |
| :--- | :--- | :--- |
| **🧅 Plano DNS Blindado** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 perfis (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), rotação `IsolateSOCKSAuth`, `CookieAuthentication 1`, bloqueio WFP de DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IPs DoH `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 sinais locais (DGA, phishing/homoglifos, tunneling TXT/NXDOMAIN, Fast-Flux, beaconing), cache HMAC com sal, allowlist respeitada na triagem, redação estrita fora de `AI_MODE=full` e quarentena atômica com rollback. |
| **🔎 Snort IDS Perimetral** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 regras locais ASCII** validadas com `snort -T` (DoH bypass TCP/UDP/SNI, DNS tunneling, vazamentos `.onion`, C2 Cobalt Strike/Sliver/IRC, movimentação lateral WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` antiruído, ACL por escopos e notificações `ntfy` DPAPI via Tor fail-closed. |
| **🐕 Autorreparação e ACL** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Watchdog v3.1 escalonado, failsafe fail-closed por padrão, analisador a cada 60 s, arbitragem limpa da porta 53 (`IcsDnsEnabled=0`), remoção automática de ACEs residuais (`S-1-5-21-...`), desativação de LLMNR/NetBIOS/WPAD/SMBv1 e manifesto SHA-256 + Authenticode. |

> [!IMPORTANT]
> **Duas releases compatíveis para o Snort IDS:** O núcleo DNS + XDR é publicado aqui com **76 regras integradas**; o **Snort IDS** conta ainda com repositório próprio ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) para implantações autônomas sem AdGuard/Tor. Guia completo em [SNORT_WINDOWS_INTEGRATION.pt.md](SNORT_WINDOWS_INTEGRATION.pt.md).

### ⚠️ Riscos Conhecidos e Limitações Operacionais

1. **GoodbyeDPI (`WinDivert`) e anticheats/EDRs:** alguns anticheats em modo kernel (*Vanguard*, *EAC*, *BattlEye*) podem entrar em conflito com `WinDivert64.sys`; você pode parar o `GoodbyeDPI` sem perder o DNS via Tor nem o Fortress XDR.
2. **Latência fria no Tor:** o primeiro cache miss sobre 3 saltos leva `200–800 ms`; o cache otimista de 32 MB em RAM absorve repetições em **0 ms**.
3. **TLDs de alto risco:** `.zip`, `.mov`, `.country`, etc. são bloqueados por padrão; adicione exceções pontuais (`@@||exemplo.zip^`) no AdGuard caso precise de algum.

---

## 🔴 Nível 4 — Profundo: Fortress XDR Local v4.5.2, Modelo STRIDE e 5 Projetos (`v3.1 → v5.0`)

### 🧬 Fortress XDR Local (v4.5.2 — 100% Offline)

O diretório [`fortress-xdr/`](fortress-xdr/README.txt) inclui o código-fonte completo do motor XDR local sem dependências de nuvem (os modelos `.onnx`/`.gguf` e bancos SQLite são treinados ou baixados localmente em `C:\FortressXDR\` e nunca enviados ao repositório):

- **Motores e sensores nativos:** API loopback `127.0.0.1:18443` (Bearer 256-bit), **4 motores ONNX** (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) com verificação SHA-256 fail-closed (`xdr_integrity.py`), **400 regras Sigma**, **YARA lazy** (TTL 120 s), leitor **Sysmon nativo `wevtapi.dll`** (zero subprocessos PowerShell), **JA4 em streaming** (`tshark`), detector **DNS Bypass** (Sysmon 3 vs 22 + cache `Dnscache`), **Memscan RWX HVCI** e **Grafo Temporal** anti-FP.
- **LLM 8B sob demanda e Red Team verificado:** `Foundation-Sec-8B-Instruct-Q4_K_M.gguf` com consenso **Advogado do Diabo**, limpeza de órfãos e **0 MiB VRAM em repouso** (~15–85 MB RAM). Métricas Red Team reais: **`0/520` FP**, `98,64%` DGA (`100%` dicionário), `100%` tunneling/phishing/bypass e `20/20` Kill Chains. Opera em **`DRY_RUN=1`** por padrão.

### 🗺️ 5 Projetos Especializados e 28 RFC Issues (`#6`–`#33`)

A pesquisa aprofundada de evolução (`v3.1 → v5.0`) divide-se em **5 Projetos temáticos**, **5 Milestones** e **28 RFC Issues técnicos**:

| Projeto | Foco de pesquisa profunda | Issues RFC |
| :--- | :--- | :---: |
| **1. IA Local e Fortress XDR Next-Gen** | GNN GraphSAGE ONNX, 4 adaptadores QLoRA GGUF, treinamento adversarial + Conformal Prediction, Active Learning + RAG vetorial, ETW-TI/Sleep Mask e autorresposta reversível | `#6`–`#11`, `#23`, `#32` |
| **2. Servidor DNS, Privacidade e Criptografia** | Sharding multi-DoH HMAC, **ODoH (RFC 9230)** sobre Tor, pinning **SPKI + Pós-Quântico `X25519MLKEM768` (RFC 10024)**, anti-rebinding, SMHNR + Event Log, Portal Cativo, ECH e Decoy v2 | `#12`–`#19` |
| **3. Snort IDS, Suricata JA4 e NIDS Next-Gen** | Suíte PCAP offline em CI, pipeline bidirecional Snort↔XDR↔AdGuard, atualizador ET Open via Tor, **Snort 3 Win64 Npcap** e **Suricata 7/8 + JA4 nativo + EVE JSON** | `#20`–`#24` |
| **4. Kernel WFP, Arti Rust, Antiforense e Hyper-V** | Killswitch WFP `default-deny`, **Arti (Rust) + Vanguards + CGO**, hora anônima NTS/`sdwdate` + NCSI passivo + sem `hiberfil.sys` e gateway Hyper-V Whonix + modo amnésico RAM-only | `#25`–`#28` |
| **5. Supply Chain, AllSigned, Linux/OpenWrt e Qualidade** | `NT SERVICE`, PowerShell `AllSigned` (TPM) + manifesto HMAC-DPAPI, SBOM CycloneDX + ZIP reproduzível + OpenSSF Scorecard ≥ 9.0, fuzzing, Dashboard `127.0.0.1` + Prometheus e Linux `systemd`/eBPF/VLAN | `#29`–`#33` |

Para criar e vincular automaticamente os **5 Projetos** na aba **Projects** do GitHub:

```powershell
gh auth refresh -s project,read:project
powershell.exe -ExecutionPolicy Bypass -File tools\sync-github-project.ps1
```

Detalhes completos em [docs/ROADMAP-5.0.0.pt.md](docs/ROADMAP-5.0.0.pt.md), [docs/THREAT-MODEL.pt.md](docs/THREAT-MODEL.pt.md) e [Issues RFC](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues).

---

## 📁 Estrutura do Repositório

```text
adguardhome-tor-dns-fortress/
├── INSTALAR-TODO.cmd / COMPROBAR.cmd / DESINSTALAR.cmd / LEEME-PRIMERO.txt  # Nível 1: 1 clique
├── COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd / verify_snort.ps1 / revert_snort.ps1
├── config/                     # Modelos AdGuard, Tor, Unbound, Snort (76 regras), PSL e .env.example
├── scripts/                    # Instalador, ponte DoH/Tor, AI DNS Sentinel (5 módulos), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Motor XDR Local v4.5.2 (14 módulos Python, Sysmon XML, training ONNX/QLoRA, Red Team, 20 testes)
├── launchers/                  # Lançadores silenciosos .vbs sem busca insegura no PATH
├── extras/snort/               # Wrappers, regras sincronizadas e filtros event_filter (threshold.append)
├── tests/                      # 140 testes guard + 11 IA + 3 admin + fixtures PowerShell
├── tools/                      # Validadores CI (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Contêineres endurecidos Linux (read_only, cap_drop ALL, loopback only)
├── docs/                       # Instalação fácil, Arquitetura, Threat Model STRIDE, Roadmap v5.0, Limites (12 idiomas)
├── .github/                    # CI 7 jobs, CodeQL v4 (JS + Python), Release SLSA, modelos Issue/PR/RFC
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Wiki Oficial e Documentação Completa (12 Idiomas, Ordem Progressiva)

| Nível | Documento no Repo | Página na Wiki | Conteúdo |
| :---: | :--- | :--- | :--- |
| 🟢 1 | [docs/INSTALACION-FACIL.pt.md](docs/INSTALACION-FACIL.pt.md) | [Guia de Instalação 1-Click](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Instalação super simples passo a passo para iniciantes |
| 🟢 1 | [docs/EDICIONES-WINDOWS.pt.md](docs/EDICIONES-WINDOWS.pt.md) | [Solução Porta 53 Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Compatibilidade Windows Home/Pro/Ent e arbitragem porta 53 |
| 🟡 2 | [docs/TROUBLESHOOTING.pt.md](docs/TROUBLESHOOTING.pt.md) | [Runbook e Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Recuperação, campus/VPN, portais cativos e suporte diário |
| 🟡 2 | [docs/ANALYZER.pt.md](docs/ANALYZER.pt.md) | [Hardening de Navegadores e OS](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas) | Analisador 1 min, ECH, DoH desativado e protocolos LAN |
| 🟠 3 | [docs/ARCHITECTURE.pt.md](docs/ARCHITECTURE.pt.md) | [Arquitetura e Fluxo de Dados](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | Topologia de 6 camadas, perfis DNS, XDR e antimanipulação |
| 🟠 3 | [SNORT_WINDOWS_INTEGRATION.pt.md](SNORT_WINDOWS_INTEGRATION.pt.md) | [Snort IDS Nativo Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 regras, Npcap + WinDivert, DPAPI/Tor `ntfy` e gerenciador |
| 🟠 3 | [docs/VERIFICACION-CERO-CONFIANZA.pt.md](docs/VERIFICACION-CERO-CONFIANZA.pt.md) | [Sentinela AI e Tráfego Chamariz](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 18 sinais IA DNS, Decoy CSPRNG e testes destrutivos |
| 🔴 4 | [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Local e IA](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, LLM 8B, Sysmon `wevtapi.dll`, JA4, DNS Bypass e Memscan |
| 🔴 4 | [docs/THREAT-MODEL.pt.md](docs/THREAT-MODEL.pt.md) | [Verificação Zero-Trust](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | Matriz STRIDE/LINDDUN, ativos críticos e limites reais |
| 🔴 4 | [docs/ROADMAP-5.0.0.pt.md](docs/ROADMAP-5.0.0.pt.md) | [Roadmap, Pesquisa e Projetos](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 5 Projetos temáticos, 28 RFC Issues (`#6`–`#33`) e 5 Milestones |
| 🔴 4 | [docs/LIMITS.pt.md](docs/LIMITS.pt.md) | [Benchmarks e Desempenho](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Limites transparentes, 0 ms cache e 0 MiB VRAM em repouso |

---

## 💚 Apoiar o Projeto e Licença

Projeto 100% código aberto sob a [Licença MIT](LICENSE). Se ele for útil para você, pode apoiá-lo diretamente em **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Autor:** [@jpscalero](https://github.com/jpscalero)
- **Políticas:** [CHANGELOG.pt.md](CHANGELOG.pt.md) · [AUDITORIA.pt.md](AUDITORIA.pt.md) · [SECURITY.pt.md](SECURITY.pt.md) · [CONTRIBUTING.pt.md](CONTRIBUTING.pt.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
