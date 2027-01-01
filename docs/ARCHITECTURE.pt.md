# 🏛️ Arquitetura de Segurança, Privacidade e XDR Multicamada (v3.0.0)

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Diagrama de Arquitetura e Fluxo de Dados (6 Camadas)

```mermaid
flowchart TD
    subgraph Host ["💻 Host Local Windows 11 / 10"]
        Apps["🌐 Navegadores + Aplicações<br/>(DoH nativo e WebRTC desativados)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>CSPRNG + Jitter Dinâmico"]
        Apps -->|DNS UDP/TCP 53| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph LocalAI ["🧠 Defesa IA + Fortress XDR v4.5.2 (Loopback)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 features · Baseline · Feedback HMAC"]
            XDR["🧬 Fortress XDR (127.0.0.1:18443)<br/>4 ONNX · 400 Sigma · YARA lazy · SHA-256"]
            Sysmon["📡 Sysmon wevtapi.dll + JA4 tshark<br/>+ DNS Bypass (3 vs 22) + Memscan RWX"]
            Graph["🕸️ Grafo Temporal 900s + LLM 8B<br/>Foundation-Sec-8B + Advogado do Diabo"]
            Sentinel <-->|Bearer 256-bit| XDR
            Sysmon --> XDR
            XDR --> Graph
        end

        subgraph Ops ["🐕 Supervisão e NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Analisador 1 min + Guardião 10 min"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 regras)<br/>DoH Bypass · Tunneling · C2 · Lateral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Supervisiona e Repara| AGH
        Watchdog -.->|Supervisiona e Repara| Snort
    end

    subgraph Anon ["🧅 Anonimato e Anti-DPI"]
        Bridge["🔌 Ponte DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Unbound Recursivo (127.0.0.1:5335)<br/>Perfil privacy · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Fragmentação TCP · Ofuscação SNI"]
    end

    subgraph Net ["🌍 Rede Externa"]
        Upstreams["🔒 Quad9 + Cloudflare DoH via Tor<br/>ou Root DNSSEC"]
        Onion["🧅 Rede .onion"]
    end

    AGH -->|Perfil tor| Bridge
    AGH -->|Perfil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Notificações DPAPI via Tor| Tor
    Tor --> Upstreams
    Tor --> Onion
    Unbound --> Upstreams
```

---

## Princípios Fundamentais de Projeto

### 1. Política Zero-Leak e Fail-Closed
- **EDNS Client Subnet (ECS) desativado** e `Refuse ANY` ativo para impedir amplificação e exposição de sub-rede.
- **Arbitragem limpa da porta `53`:** `IcsDnsEnabled=0` neutraliza o sequestro do `SharedAccess` sem manipular DLLs assinadas do Windows.
- **Bloqueio perimetral WFP:** fechamento de saída para UDP/TCP `53`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IPs DoH públicos conhecidos na porta `443`. Em `failsafe-dns.ps1`, o comportamento é *fail-closed* por padrão (`FAILSAFE_ALLOW_FAILOPEN=1` apenas se o operador optar explicitamente por contingência aberta).

### 2. Anonimização Multisalto e Perfis DNS Comutáveis
- **Perfil `tor` (padrão):** `Aplicação -> 127.0.0.1:53 (AdGuard) -> 127.0.0.1:5336 (doh-tor-bridge.js) -> 127.0.0.1:9050 (Tor SOCKS5) -> Quad9 principal / Cloudflare reserva`. A ponte valida TLS, remove `User-Agent`, adiciona *EDNS0 Padding* RFC 8467 em blocos de 128 B e rotaciona circuitos RFC 1929 (`IsolateSOCKSAuth`) com arrefecimento reativo. As consultas `.onion` vão diretamente para `127.0.0.1:5350`.
- **Perfil `privacy` (Unbound recursivo):** `Aplicação -> 127.0.0.1:53 -> 127.0.0.1:5335 (Unbound) -> Raiz DNS -> TLD -> Autoritativo`. Valida DNSSEC localmente, aplica *QNAME Minimisation*, filtra IPs privados (`private-address:` anti-rebinding) e elimina qualquer resolvedor intermediário de terceiros.
- **Comutação atômica:** `scripts/apply-dns-profile.ps1` reescreve unicamente o bloco `FORTRESS-UPSTREAM`, valida com `AdGuardHome.exe --check-config` e reverte automaticamente diante de qualquer falha.

### 3. Evasão Anti-DPI e Privacidade do Navegador
- **GoodbyeDPI (`WinDivert64.sys`)** fragmenta o handshake TLS inicial e ofusca o SNI contra firewalls estatais ou de ISPs sem interferir no driver Npcap do Snort.
- **`harden-browser-privacy.ps1`** desativa o DoH embutido de Chrome, Edge, Brave e Firefox via política de sistema, isola cookies e bloqueia vazamentos diretos de WebRTC.
- **`harden-network-protocols.ps1`** desativa LLMNR, NetBIOS sobre TCP/IP, WPAD e SMBv1 (reversível com `-Undo`).

---

## Camada de Inteligência Artificial DNS e Fortress XDR Local (v4.5.2)

### 1. AI DNS Sentinel (`scripts/ai_dns_*.js`)
- **`ai_dns_features.js`** extrai 18 sinais locais sobre cada domínio, tipo de consulta (`TXT`/`NULL`/`ANY`), proporção `NXDOMAIN` e respostas: entropia de Shannon, DGA de dicionário, phishing/homoglifos IDN, DNS tunneling, Fast-Flux e beaconing temporal.
- **`ai_dns_baseline.js` e `ai_dns_feedback.js`** mantêm perfis locais de normalidade e uma allowlist auditável respeitada antes de escalar ao XDR.
- **`ai_dns_guard.js`** consulta `POST http://127.0.0.1:18443/v1/analyze/dns` com token Bearer de 256 bits, oculta domínios fora de `AI_MODE=full` e grava o cache de domínios avaliados exclusivamente como hashes HMAC com sal local.

### 2. Fortress XDR Local (`fortress-xdr/src/`)
- **Motores rápidos em CPU (`xdr_engines.py`):** 4 modelos ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) com verificação SHA-256 obrigatória (`xdr_integrity.py`), 400 regras Sigma com avaliação OR/`|all`/`filter` e motor YARA de carregamento preguiçoso que libera memória após 120 s sem uso.
- **Sensores nativos ao vivo:**
  - `xdr_sysmon.py`: leitura incremental nativa via `wevtapi.dll` (`EvtQuery`/`EvtNext`/`EvtRender`) sobre Sysmon (IDs 1, 3, 8, 10, 11, 12–14, 22), PowerShell 4104, Security e System com zero subprocessos PowerShell.
  - `xdr_ja4.py`: sensor TLS ClientHello em streaming contínuo (`tshark -l -n -Q`) com alimentação ao grafo e detecção de impressões digitais maliciosas ou sem SNI.
  - `xdr_dns_bypass.py`: cruza Sysmon ID 3 (rede) com Sysmon ID 22 (DNS) e cache do host `Dnscache` em janela de 300 s (deduplicação 60 s) para detectar conexões diretas a IP público sem resolução prévia.
  - `xdr_memscan.py`: varredura passiva somente leitura (`VirtualQueryEx`) compatível com HVCI/VBS em busca de regiões privadas RWX/YARA em processos não JIT.
- **Correlação e consenso LLM (`xdr_graph.py` + `xdr_llm_orchestrator.py`):** grafo direcionado temporal de 900 s com deduplicação anti-FP; somente diante de ameaças de alto sinal inicia sob demanda `llama-server.exe` (`Foundation-Sec-8B-Instruct-Q4_K_M.gguf`), contrapõe o especialista ao **Advogado do Diabo**, limpa órfãos automaticamente na inicialização e libera a GPU para **0 MiB VRAM** após 60 s de inatividade.

---

## IDS Passivo de Rede (Snort 2.9.20 Win64 — 76 Regras)

- **Captura não intrusiva (`scripts/setup-snort.ps1`):** o Snort escuta em modo passivo na NIC física via **Npcap** (`AdminOnly=1`, `checksum_mode: none`), coexistindo com `WinDivert`.
- **Cobertura (`config/local.rules`, 76 regras `SID 1000001`–`1000133`):** domínios monitorados HTTP/DNS/SNI, ICMP, Nmap (SYN/FIN/XMAS/NULL/Payload), força bruta SSH/RDP/SMB, vazamentos DNS `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **DoH direto TCP/UDP `443` e SNI**, consultas DNS superdimensionadas (tunneling), vazamento `.onion`, portas C2 modernas (Cobalt Strike/Sliver/IRC), movimentação lateral (WinRM/WMI/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) e descoberta LAN (mDNS/LLMNR/NBT-NS/WPAD).
- **Notificações fail-closed e integração com XDR:** `snort-notify.ps1` executa sob `LOCAL SERVICE` (`S-1-5-19`), lê credenciais criptografadas com DPAPI (`C:\Snort\etc\notify.env`), sanitiza IPs internos e envia via Tor SOCKS5 sem fallback silencioso; em paralelo, `xdr_snort.py` ingere `alert.ids` no grafo do Fortress XDR.

---

## Camada Antimanipulação e Autorreparação

| Controle | Script | Mecanismo verificado |
| :--- | :--- | :--- |
| **ACL estrita com purga de SIDs** | `protect-fortress.ps1`, `repair-system.ps1`, `fortress-health.ps1` | Herança desativada (`icacls /inheritance:r`), permissões mínimas por escopos e remoção de ACEs explícitas residuais (`S-1-5-21-...`). |
| **Travas globais sem `Users`** | `fortress-health.ps1` | Mutexes separados `Global\FortressStateLock`, `Global\FortressAnalyzer` e `Global\FortressSnortService` com DACL exclusiva de `SYSTEM`/`Administradores`. |
| **Supervisão multinível** | `watchdog.ps1`, `fortress-analyzer.ps1`, `watchdog-guard.ps1` | Watchdog v3.1 escalonado (120 s pós-NEWNYM, janela de graça Tor 75 s), analisador a cada 60 s, guardião a cada 10 min e recuperação `sc failure`. |
| **Integridade SHA-256 + Authenticode** | `integrity-check.ps1`, `xdr_integrity.py` | Manifesto verificável de scripts e binários (`AdGuardHome.exe`, `tor.exe`, `unbound.exe`, `snort.exe`) + modelos ONNX/GGUF. |
| **Firewall de entrada e Linux `nftables`** | `protect-fortress.ps1`, `nftables-fortress.sh` | Portas internas (`3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`) fechadas para o exterior; tabela `inet fortress` atômica com bloqueio DoH IPv4/IPv6 no Linux. |
