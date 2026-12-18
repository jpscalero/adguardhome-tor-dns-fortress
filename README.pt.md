# 🛡️ Fortaleza de Privacidade DNS AdGuard Home + Tor

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Versão atual: 2.2.3** — Integração passiva nativa do **Snort 2.9.x Win64 IDS** (`setup-snort.ps1`, alertas `ntfy` com DPAPI roteados via Tor, supervisão do `watchdog.ps1`, `COMPROBAR_SNORT.cmd` e `revert_snort.ps1`), baseada na versão `2.2.2` e no [Roteiro 2.2.1 → 5.0.0](docs/ROADMAP-5.0.0.pt.md).

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Arquitetura de Privacidade Máxima e Evasão Anticensura para Windows 11 / 10:**  
> Um servidor DNS local **AdGuard Home** altamente endurecido, totalmente canalizado através do **Tor SOCKS5**, com evasão **GoodbyeDPI**, um **sentinela IA em tempo real**, um **gerador de tráfego chamariz** e um **watchdog autorreparável**.

> [!TIP]
> 🔰 **Nunca usou o GitHub ou o PowerShell antes?**
>
> Siga o **[guia de instalação fácil para iniciantes](docs/INSTALACION-FACIL.pt.md)**.
> Ele informa o que baixar, onde descompactar e qual botão pressionar em
> cada etapa; no final, basta clicar duas vezes em `INSTALAR.cmd`. Não é
> necessário nenhum conhecimento de programação.

---

## 🏛️ Diagrama de Arquitetura

> 📖 *Para o modelo de ameaças detalhado e o design formal de segurança, consulte [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.pt.md) e a [Wiki Oficial](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos.pt).*

```mermaid
flowchart TD
    subgraph Host ["💻 Host Local (Windows 11)"]
        Browser["🌐 Navegador (Brave / Chrome / Firefox)"]
        Decoy["🎲 Ruído DNS Chamariz (decoy_dns.js)"]
        Apps["📦 Aplicativos do Sistema"]
        
        Browser -->|Solicitação DNS UDP 0ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Jitter de Tráfego Chamariz| AGH
        Apps -->|Solicitação DNS UDP 0ms| AGH

        subgraph LocalDefense ["🧠 Módulos de Defesa Locais"]
            Centinela["🤖 Sentinela IA (ai_dns_guard.js)<br/>• Análise de Entropia DGA<br/>• Detecção de Beacons C2"]
            Watchdog["🐕 Watchdog Autorreparável (watchdog.ps1)<br/>• Supervisão de Serviços<br/>• Arbitragem da Porta 53"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Detecção Passiva de LAN &amp; Vazamentos<br/>• Alertas ntfy/Tor com Limite de Taxa"]
            Cache["⚡ Cache Otimista em RAM (32MB / 100k+ domínios)"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Monitora e Repara| AGH
        Watchdog -.->|Monitora e Repara| TorProxy
        Watchdog -.->|Monitora e Repara| GDPI
        Watchdog -.->|Monitora e Repara| Snort
    end

    subgraph EvasionLayer ["🛡️ Camada Anti-Inspeção (GoodbyeDPI)"]
        GDPI["⚡ Driver WinDivert<br/>• Segmentação TCP<br/>• Cabeçalho Host Falso<br/>• Ofuscação de SNI"]
    end

    subgraph AnonymityLayer ["🧅 Camada de Anonimização (Tor)"]
        DoHBridge["🔌 Ponte DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Serviço Tor (127.0.0.1:9050 SOCKS5)"]
        OnionDNS["🧅 Resolvedor DNS Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Rede Externa (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 primário + fallback Cloudflare via Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (fallback Cloudflare)<br/>• EDNS0 Padding + DNSSEC validado"]
        OnionNet["🧅 Rede Tor (Serviços Ocultos .onion)"]
    end

    AGH -->|Loopback DNS 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Consultas .onion| OnionDNS
    TorProxy -->|Túnel Criptografado de 3 Saltos| Resolvers
    OnionDNS --> OnionNet
```

---

## ✨ Recursos Principais

| Módulo | Função e benefício |
| :--- | :--- |
| **🧅 Túnel Tor SOCKS5 completo** | O AdGuard Home nunca se comunica com a Internet: ele usa o DNSPort do Tor `127.0.0.1:5350` (recomendado) ou a ponte local `127.0.0.1:5336` como upstream. Seu provedor (ISP) não vê nem os domínios nem o resolvedor. |
| **📈 Analisador em tempo real** | `fortress-analyzer.ps1` verifica serviços, DNS UDP/TCP, Tor, adaptadores, regras antivazamento, CPU/RAM/disco e vazamentos diretos a cada minuto. Ele repara serviços, DNS, firewall e upstream; após duas falhas, reinicia o AdGuard. Estado em `data/analyzer-state.json`, eventos em `data/analyzer-events.jsonl`. |
| **🌍 Quad9 + Cloudflare DoH via Tor** | A ponte usa o Quad9 primário (`9.9.9.9`/`149.112.112.112`) com fallback do Cloudflare (`1.1.1.1`/`1.0.0.1`), valida TLS, adiciona EDNS0 Padding RFC 8467 e encaminha o bit DO (`DOH_UPSTREAMS` configurável). |
| **⚡ Cache otimista de alta velocidade** | 32 MB de RAM para mais de 100.000 domínios. Respostas instantâneas em 0 ms para domínios recorrentes, atualizadas em segundo plano sem latência perceptível pelo usuário. |
| **🛡️ Evasão de DPI (GoodbyeDPI)** | Segmentação em nível de kernel de pacotes TCP e ofuscação de SNI para contornar firewalls governamentais, inspeção profunda de pacotes (DPI) de provedores e censura. |
| **🛠️ Correção nativa da porta 53 no Windows 11** | Inclui o script de arbitragem que neutraliza o sequestro de `0.0.0.0:53 UDP` pelo serviço `SharedAccess` (ICS / Hyper-V Default Switch). |
| **🤖 Sentinela IA em tempo real** | Script Node.js que analisa o log de consultas ao vivo, calcula a entropia de Shannon (detecção de malware DGA) e monitora beacons C2 periódicos. |
| **🎲 Gerador de tráfego chamariz** | Injeta ruído estatístico e consultas aleatórias com jitter para sites neutros e acadêmicos a fim de quebrar a criação de perfis de hábitos de navegação. |
| **🐕 Watchdog autorreparável** | Serviço supervisor em segundo plano que monitora o estado do Tor, AdGuard Home e GoodbyeDPI, reiniciando-os automaticamente em caso de falha. |
| **🌱 Resolvedor recursivo próprio (Unbound)** | Perfil `privacy`: resolve a partir da raiz com validação DNSSEC local, sem delegar ao Quad9 nem ao Cloudflare. Nenhum terceiro vê o padrão de consultas. |
| **🔐 Camada antiadulteração** | ACL somente leitura, recuperação automática de serviços, watchdog repetindo a cada 5 min, guarda a cada 10 min e um manifesto SHA256 dos scripts. |
| **🕵️ Privacidade do navegador** | Firefox com impressão digital uniforme (fuso horário UTC, localidade en-US) e cookies isolados; Chrome/Edge sem cookies de terceiros ou WebRTC direto. |
| **🔗 Endurecimento de protocolos locais** | Desativa LLMNR, NetBIOS sobre TCP/IP, WPAD e SMBv1 (servidor e cliente), fechando o envenenamento de nomes e retransmissão NTLM na LAN. Reversível com `-Undo`. |
| **🪟 Perfis de edição do Windows** | Detecta Home, Pro, Education ou Enterprise e aplica apenas o endurecimento suportado por essa edição, sem quebrar o núcleo DNS/Tor. |
| **🔎 Snort 2.9.x Win64 IDS (opcional)** | Inspeção passiva da LAN em `C:\Snort` via Npcap coexistindo com WinDivert (`scripts/setup-snort.ps1`), 27 regras locais (`config/local.rules`), alertas `ntfy` com DPAPI roteados via Tor (`scripts/snort-notify.ps1`), verificador em 1 clique (`COMPROBAR_SNORT.cmd`) e reversão (`revert_snort.ps1`). |

---

## 🪟 Compatibilidade por edição do Windows e Ethernet

O instalador detecta a edição real do sistema e adapta o endurecimento:

| Edição | Perfil | O que adiciona sobre o núcleo |
|---|---|---|
| **Home** | Básico | Apenas o núcleo DNS/Tor/firewall/failsafe/watchdog. |
| **Pro** | Avançado | Registro de log de firewall, log do Cliente DNS, auditoria do Defender (ASR/NP/CFA), App Control, BitLocker e relatórios somente leitura de Hyper-V/Sandbox. |
| **Education** | Education | Tudo do Pro mais AppLocker, Credential Guard e Application Guard, somente leitura. |
| **Enterprise** | Enterprise | Tudo do Education mais o relatório consolidado `edition-hardening.report.json`. |

A edição real prevalece: uma máquina Home não pode executar módulos do Pro, Education
ou Enterprise, e o Pro não pode executar os do Education/Enterprise, nem mesmo forçando
`-Edition` manualmente (o perfil é ajustado e um aviso é exibido).

**Funciona por Ethernet e Wi-Fi?** Sim. O instalador e o failsafe definem o
IPv4 `127.0.0.1` em cada adaptador não-loopback com um IP, incluindo adaptadores Wi-Fi,
virtuais e desconectados. O IPv6 `::1` também é aplicado quando a pilha IPv6 está
ativada; nesta máquina ela está desativada por política
(`DisabledComponents=255`), portanto não há endereço IPv6 para configurar e nenhum vazamento
por esse protocolo. O firewall bloqueia por porta (não por interface) e o
AdGuard/Tor escutam em loopback. Verifique casos especiais como VPNs que forçam
seu próprio DNS, redes apenas IPv6 ou portais cativos. A matriz completa, os
comandos de verificação e esses casos estão em
**[docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.pt.md)** e a
alteração de DNS IPv4/IPv6 em
**[docs/DNS-ALL-INTERFACES-2026-11-28.en.md](docs/DNS-ALL-INTERFACES-2026-11-28.pt.md)**.

---

## 🚀 Implantação Rápida (1 Clique)

> 🔰 **Primeira vez aqui?** Use o **[guia de instalação fácil](docs/INSTALACION-FACIL.pt.md)**.
> Baixe o ZIP do repositório, descompacte em `C:\fortaleza` e clique duas vezes em
> `INSTALAR.cmd`. O guia também explica como instalar o AdGuard Home, o Tor e o
> GoodbyeDPI passo a passo.

### Instalação fácil (Windows, sem console)

1. Baixe o repositório com **Code → Download ZIP** e descompacte-o em
   `C:\fortaleza`.
2. Instale o AdGuard Home e conclua seu assistente (crie seu usuário e senha).
3. Descompacte o Tor em `C:\Tor` e, opcionalmente, o GoodbyeDPI em `C:\GoodbyeDPI`.
4. Clique duas vezes em `INSTALAR.cmd` e siga as instruções.

Para verificar o status a qualquer momento, clique duas vezes em `COMPROBAR.cmd`.
Para desfazer as alterações, clique duas vezes em `DESINSTALAR.cmd`.

### Pré-requisitos
1. **Windows 11 ou 10 (64 bits)** com PowerShell 5.1 ou PowerShell 7+.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) instalado ou descompactado em `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) instalado como serviço (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) instalado como serviço (`service_install_russia_blacklist.cmd` ou similar).
5. [Node.js](https://nodejs.org/) (opcional, mas recomendado para o Sentinela IA e o Tráfego Chamariz).

### Instalação automatizada

> **Em uma máquina nova**, use `INSTALAR.cmd` (ou o guia fácil): este instalador
> avançado pressupõe que o AdGuard Home já tenha um administrador criado em seu
> assistente e não gera o hash da senha por conta própria.

Abra um console do PowerShell como **Administrador** e execute:

```powershell
# Clone or download the repository
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Run the automated installer
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

O instalador:
* Neutraliza o sequestro da porta 53 no Windows 11.
* Vincula o AdGuard Home exclusivamente a `127.0.0.1:53` (e `::1:53` se o IPv6 estiver ativado).
* Copia o modelo de configuração endurecido `AdGuardHome.template.yaml` caso não exista configuração anterior.
* Aponta cada adaptador não-loopback com um IP para `127.0.0.1`; adiciona `::1` apenas se a pilha IPv6 estiver ativada.
* Detecta Windows Home/Pro/Education/Enterprise e aplica o endurecimento que cada edição permite.
* Aplica o perfil DNS escolhido (`-Profile tor|speed|censorship|privacy`); `tor` registra a ponte DoH/Tor e `privacy` implanta o Unbound recursivo.
* Normaliza a impressão digital do navegador e isola cookies (`harden-browser-privacy.ps1`).
* Desativa LLMNR, NetBIOS sobre TCP/IP, WPAD e SMBv1 (`harden-network-protocols.ps1`).
* Endurece scripts, serviços e tarefas contra adulteração (`protect-fortress.ps1`).
* Registra o Watchdog com repetição a cada 5 minutos, o analisador a cada minuto e seu guarda a cada 10.
* Executa a suíte de verificação de 28 itens (e opcionalmente integra o Snort IDS com `-IncludeSnort` ou `scripts\setup-snort.ps1`).

Perfil recursivo próprio (opcional, recomendado para privacidade máxima):

```powershell
# The official Unbound ZIP is downloaded separately and its SHA256 is verified
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Back to the DoH-over-Tor profile (local bridge 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

O instalador também aceita `-Profile tor|speed|privacy|censorship`; se você escolher
`privacy` sem ter implantado o Unbound, ele avisa e usa `tor`.

---

## 🧪 Verificação e Diagnóstico

Para verificar a qualquer momento se a fortaleza está rodando a 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Saída esperada:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Advanced
   Edition hardening: 7 module(s), 0 warning(s)

[1] Port 53 UDP bound exclusively to AdGuard Home... OK
[2] Tor SOCKS5 tunnel listening and anonymous exit (127.0.0.1:9050)... OK
[3] Tor native DNS port listening (UDP 127.0.0.1:5350)... OK
[4] Local DNS resolution on 127.0.0.1:53 (github.com)... (159ms) OK
[5] Native Tor .onion domain resolution (Virtual IP 10.x.x.x)... OK
[6] Active blocking of telemetry and risky domains (NXDOMAIN)... OK
[7] GoodbyeDPI service (Anti-DPI / WinDivert)... OK
[8] AI Sentinel for DGA/C2 detection (ai_dns_guard.js)... OK
[9] Anti-fingerprinting decoy traffic generator (decoy_dns.js)... OK
[10] Neutralization of port 53 hijacking (SharedAccess/ICS)... OK
[11] Restricted config\.env permissions (no Users/AppContainer)... OK
[12] Active DoT 853 and mDNS 5353 anti-leak rules... OK
[13] Recent watchdog heartbeat (< 120 s)... OK
[14] Failsafe scheduled task registered... OK
[15] Browser DoH disabled by policy (Chrome/Edge)... OK
[16] AdGuardHome binary integrity (registered hash)... OK
[17] Real Windows DNS points to the fortress over IPv4 (IPv6 ::1 if enabled)... OK
[18] Active DNS profile (DoH/Tor bridge or Unbound)... OK
[19] Watchdog with repeat and anti-tampering guard registered... OK
[20] Protected directory and services with automatic recovery... OK
[21] Script integrity and sensitive ports closed to the outside... OK
[22] LLMNR, NetBIOS, WPAD and SMBv1 disabled (local network)... OK
[23] Secure upstream DNS and AdGuard with no direct DNS connections... OK
[24] Privacy profile without third-party resolver in the path... OK
[25] Opt-in external alerts (ntfy/Telegram) without query data... OK
[26] Tor direct exit or obfs4/snowflake bridges... OK
[27] Verified upstream rotation with zero drift... OK
[28] v2.2 hardening (authenticated ControlPort, DoQ 853/UDP, DoH IPs)... OK

==========================================================
   ✅ ALL TESTS PASSED (28/28): FORTRESS 100% ACTIVE
==========================================================
```

Para verificar também o **Snort IDS** em 1 clique: clique duas vezes em `COMPROBAR_SNORT.cmd` (ou execute `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

Para obter prova independente (sem depender apenas de verificações internas) de que não há vazamentos de DNS, bloqueios placebo ou ilusões de cache obsoleto — incluindo testes negativos contra `8.8.8.8`/`853`, DNSSEC quebrado (`dnssec-failed.org`), verificação de saída Tor ao vivo, crescimento de pacotes em `alert.ids` e verificações SHA-256 — consulte [docs/VERIFICACION-CERO-CONFIANZA.en.md](docs/VERIFICACION-CERO-CONFIANZA.pt.md).

---

## 📈 Analisador em tempo real

O instalador registra `AdGuardHome_Fortress_Analyzer`, que executa um ciclo
a cada minuto. O analisador verifica os serviços `AdGuardHome`, `tor` e `GoodbyeDPI`,
DNS real sobre UDP e TCP, DNSPort 5350, ponte 5336 apenas se o YAML
a usar, adaptadores, regras antivazamento, heartbeat, CPU, RAM e disco. Se algo
falhar, ele inicia serviços, reaplica `127.0.0.1`, reativa regras e, se a
ponte configurada não responder mas 5350 responder, altera o upstream para
`127.0.0.1:5350`. Após duas falhas de DNS, ele reinicia o AdGuard com um tempo de espera (cooldown).

```powershell
# A manual pass (the scheduled task already does it every minute)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# State, events and log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Os alertas são registrados em `data/analyzer-events.jsonl` e `analyzer.log`;
opcionalmente (opt-in) você pode ativar alertas externos via `ntfy` ou Telegram.
Detalhes e limites em [docs/ANALYZER.en.md](docs/ANALYZER.pt.md).

## 🔎 Novidades da 2.2.3 — Snort 2.9.x Win64 IDS Nativo

- **Implantação automatizada (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: configura o Snort 2.9.x Win64 em modo passivo no adaptador de LAN físico via **Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), coexistindo perfeitamente com `WinDivert` (GoodbyeDPI) sem tocar na porta `53`.
- **27 regras locais (`SID 1000001`–`1000081`)**: detectam domínios monitorados, pings ICMP na LAN, varreduras Nmap (SYN/FIN/XMAS/NULL/Payload), tentativas de conexão SSH (`:22`) e RDP (`:3389`), vazamentos de DNS/DoT fora do AdGuard/Tor, tráfego de descoberta mDNS/LLMNR/NBT-NS e ataques WPAD.
- **Serviço persistente, push DPAPI/Tor e rotação (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: serviço NSSM `SnortIDS`, autorreparo do Watchdog, rotação de `alert.ids` e alertas `ntfy` criptografados por DPAPI roteados via Tor SOCKS5 (`127.0.0.1:9050`) com limitação de taxa e sanitização de IP interno.
- **Verificação em um clique e reversão limpa**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) e `revert_snort.ps1`. Guia técnico completo em [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.pt.md).

```powershell
# Preview or install Snort IDS integrated with The Fortress (Administrator)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Verify Snort + The Fortress or cleanly remove only Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ Novidades da 2.2.0 — Endurecimento criptográfico e cadeia de suprimentos

- **Ponte DoH sem impressão digital + EDNS0 Padding (`scripts/doh-tor-bridge.js`)**: remove o cabeçalho estático `User-Agent`, preenche pacotes DNS em blocos de 128 bytes (RFC 8467) e rotaciona credenciais SOCKS5 `IsolateSOCKSAuth` a cada 10 minutos.
- **`ControlPort 9051` do Tor autenticado (`CookieAuthentication 1`)**: impede acesso local sem privilégios ao controle do Tor enquanto `watchdog.ps1` e `tor-bridges.ps1` se autenticam via cookie/senha automaticamente.
- **Bloqueio anticontorno para DoQ (`853/UDP`) e IPs DoH públicos (`443`)**: aplicado no Firewall do Windows e no `nftables` (e alternado de forma limpa por `failsafe-dns.ps1` durante fallback de emergência).
- **Criptografia DPAPI para segredos `.env` (`scripts/protect-env-secrets.ps1`)** e consultas Gemini AI tuneladas via Tor (`AI_USE_TOR=1`, fail-closed).
- **Verificação de binários Authenticode + CI/Release endurecidos**: checagens de assinatura de binários no manifesto SHA-256, GitHub Actions fixadas por SHA imutável, varredura JS com **CodeQL** e atestações de release **SLSA Provenance**.

```powershell
# Inspect status or encrypt config\.env secrets with Windows DPAPI (Administrator)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ Novidades da 2.1.0 — Endurecimento de rede e Tor

- **Pontes Tor assistidas (`scripts/tor-bridges.ps1`)**: detectam bloqueio do Tor
  via `ControlPort 9051` (migração idempotente com `-EnsureControl`) ou
  falhas persistentes de saída, e aplicam `snowflake` ou `obfs4` após validar
  com `tor.exe --verify-config` e salvar um backup `.bak-bridges-*`.
  Reversível com `-Undo`.
- **Rotação de upstream verificada (`scripts/rotate-upstream.ps1`)**: testa a
  resolução e DNSSEC (bit `AD`) em `127.0.0.1:5336`, `127.0.0.1:5350` e
  `127.0.0.1:5335` antes de alternar; requer `UPSTREAM_ROTATION=1` em
  `config/.env` (tarefa diária `AdGuardHome_Fortress_UpstreamRotate` às 04:00),
  valida invariantes YAML + `--check-config` e reverte automaticamente se a
  verificação da porta 53 pós-troca falhar.
- **Alertas externos opt-in (`scripts/fortress-alerts.ps1`)**: notificam via
  `ntfy` (`https://` ou `http://127.0.0.1`/`localhost`) ou Telegram (TLS 1.2+)
  quando o pipeline cai ou o failsafe entra em modo de emergência. Enviam apenas host,
  nível, código, mensagem fixa e carimbo de data/hora UTC (nunca domínios ou consultas),
  com limitação de taxa por `ALERT_MIN_INTERVAL`.
- **Regras antivazamento Linux com `nftables` (`scripts/linux/nftables-fortress.sh`)**:
  tabela isolada `inet fortress` usando o UID numérico do Tor (`--tor-uid N`),
  `--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` e `--status`.

Chaves opt-in adicionadas a `config/.env` (migradas automaticamente pelo instalador
sem sobrescrever valores existentes): `UPSTREAM_ROTATION`, `UPSTREAM_CANDIDATES`,
`ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`, `TELEGRAM_BOT_TOKEN`,
`TELEGRAM_CHAT_ID` e `ALERT_MIN_INTERVAL`.

```powershell
# Tor bridges check and torrc validation
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Upstream rotation verification / dry-run (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Opt-in external alerts status
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ Riscos Conhecidos e Limitações Operacionais

Antes de implantar a fortaleza em ambientes de produção ou máquinas de jogos
diárias, tenha em mente os seguintes aspectos técnicos:

1. **Impacto do GoodbyeDPI / WinDivert em sistemas anti-cheat e EDRs**:
   - O GoodbyeDPI usa o driver de filtragem de pacotes em nível de kernel [WinDivert](https://reqrypt.org/windivert.html).
   - Alguns sistemas anti-cheat de jogos modernos (por ex., *Vanguard*, *Easy Anti-Cheat*, *BattlEye*) ou soluções EDR corporativas podem detectar a presença ou injeção de pacotes do WinDivert como atividade anômala ou conflito de hooks. Se você tiver incompatibilidades, pode pausar ou desinstalar o serviço GoodbyeDPI sem afetar a resolução de DNS local através do Tor.
2. **Latência inicial de resolução DNS via Tor**:
   - Consultas DNS que atravessam os três saltos da rede Tor experimentam uma latência típica de **200 ms a 800 ms** na primeira consulta (cache miss).
   - No entanto, graças ao **cache otimista em RAM** (32 MB / 100.000+ registros), consultas posteriores para domínios frequentes são respondidas instantaneamente em **0 ms**, sendo atualizadas em segundo plano sem penalizar a experiência de navegação.
3. **Bloqueio preventivo de TLDs de alto risco (`.zip`, `.mov`, etc.)**:
   - A configuração padrão bloqueia domínios que usam TLDs frequentemente associados a campanhas de phishing e falsificação de extensões de arquivo (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream`, etc.). Se você precisar acessar um site corporativo legítimo sob esses TLDs, pode adicionar uma regra de exceção em `Filters -> Custom rules` no painel web do AdGuard Home (por ex., `@@||example.zip^`).
4. **Redes universitárias / corporativas, portais cativos e VPNs**:
   - Em redes de campus ou empresariais, o failsafe vê TCP `127.0.0.1:53` ativo e mantém a porta `53` de saída bloqueada enquanto uma VPN Split-DNS ou Kill-Switch de VPN colide com as regras WFP e `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Consulte o diagnóstico completo, os modos de coexistência e o procedimento limpo de pausa temporária em [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.pt.md).

---

## 📁 Estrutura do Repositório

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Hardened AdGuard Home master configuration
│   ├── torrc.template                # Hardened Tor service configuration
│   ├── unbound.conf.template         # Recursive resolver: loopback only + DNSSEC
│   ├── snort.conf.template           # Passive Snort 2.9.x Win64 template (checksum_mode: none)
│   ├── local.rules                   # 27 local IDS rules (Nmap, SSH, RDP, DNS leaks, WPAD, mDNS)
│   └── .env.example                 # Environment variables and sample credentials
├── scripts/
│   ├── install_fortress.ps1         # Automated installer for Windows 11/10
│   ├── test_fortress.ps1            # Health and diagnostic verification suite
│   ├── watchdog.ps1                 # Supervision and self-recovery watchdog (includes SnortIDS)
│   ├── setup-snort.ps1              # Passive Snort 2.9.x Win64 + Npcap + NSSM integration
│   ├── snort-notify.ps1             # DPAPI-encrypted ntfy push watcher via Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotation and archiving for C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Real-time analyzer, state and repairs
│   ├── windows-edition.ps1          # Home/Pro/Education/Enterprise detection
│   ├── apply-edition-hardening.ps1  # Reversible hardening per edition
│   ├── ai_dns_guard.js              # AI sentinel for threat and DGA detection
│   ├── decoy_dns.js                 # Decoy traffic generator and obfuscation
│   ├── setup-unbound.ps1            # Installs the recursive resolver (verified hash)
│   ├── apply-dns-profile.ps1        # tor / speed / censorship / privacy profiles
│   ├── rotate-upstream.ps1          # Verified upstream rotation with DNSSEC and rollback
│   ├── tor-bridges.ps1              # obfs4/snowflake bridges with --verify-config and ControlPort
│   ├── fortress-alerts.ps1          # Opt-in external alerts via ntfy/Telegram (no query data)
│   ├── doh-tor-bridge.js            # DNS-over-HTTPS bridge over SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, services, watchdog, firewall, integrity
│   ├── watchdog-guard.ps1           # Revives the watchdog and repairs rules/services
│   ├── integrity-check.ps1          # SHA256 manifest and restoration
│   ├── harden-browser-privacy.ps1   # Uniform fingerprint and isolated cookies
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 disabled
│   └── linux/nftables-fortress.sh   # Linux nftables anti-leak rules (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Silent background launcher for the Watchdog
│   ├── start_ai_guard.vbs           # Silent launcher for the AI Sentinel
│   └── start_decoy.vbs              # Silent launcher for the Decoy Traffic
├── docs/
│   ├── ARCHITECTURE.md              # Technical documentation and threat model
│   ├── EDICIONES-WINDOWS.md         # Per-edition matrix and Ethernet behaviour
│   └── WINDOWS_PORT_53_FIX.md       # In-depth explanation of the SharedAccess fix
├── tools/                           # Utility scripts for migration and advanced hardening
│   ├── build_master_fortress.js     # Unified configuration builder
│   ├── apply_full_frontier_hardening.js # Local TLS optimizer and amnesic logs
│   ├── apply_maximum_hardening.js   # Bogus NXDOMAIN and TTL protection injector
│   ├── apply_server_security_privacy.js # Private network restrictions and rate limiting
│   └── update_adguard_settings.js   # Selective updater for rules and bootstraps
├── COMPROBAR_SNORT.cmd              # One-click check for Snort IDS + The Fortress
├── verify_snort.ps1                 # Comprehensive Snort IDS verification suite
├── revert_snort.ps1                 # Clean Snort rollback without touching AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Complete technical guide for Snort 2.9.x on Windows 11
├── CHANGELOG.md                     # Detailed log of versions and fixes
├── CONTRIBUTING.md                  # Contribution guide and coding standards
├── SECURITY.md                      # Security policy and vulnerability reporting
├── .gitignore                       # Strict protection of credentials, logs and keys
├── LICENSE                          # MIT License
└── package.json                     # Project metadata
```

---

## 📚 Wiki Oficial e Documentação Completa

Toda a documentação técnica exaustiva está disponível na **[Wiki Oficial do GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

* 📖 **[Manual Mestre da Fortaleza (wiki-adguard)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard.pt)**: filosofia, modelo de ameaças, diagramas e configuração completa.
* 🏛️ **[Arquitetura e Fluxo de Dados](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos.pt)**: diagrama de sequência temporal, cache otimista em RAM e ciclo de pacotes.
* 🔒 **[Criptografia DNSSEC & Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica.pt)**: cadeia de confiança (KSK/ZSK/RRSIG) e neutralização de sequestro pelo provedor.
* 🛠️ **[A Solução Definitiva da Porta 53 no Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11.pt)**: engenharia reversa de `ipnathlp.dll`, uso de `IcsDnsEnabled` e arbitragem de sockets.
* 🤖 **[Sentinela IA e Tráfego Chamariz](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo.pt)**: algoritmo de entropia de Shannon para DGA, beacons C2 e jitter aleatório (20-55s).
* 🎯 **[Listas de Bloqueio e Feeds de Ameaças](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia.pt)**: diretório de listas ativas, sintaxe avançada e feeds dinâmicos (URLhaus/ThreatFox).
* 🌐 **[Endurecimento de Navegadores e Sistema](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas.pt)**: Encrypted Client Hello (ECH), desativação de LLMNR, NetBIOS e WPAD no Windows.
* 🔎 **[Snort 2.9.x IDS Nativo no Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11.pt)**: integração passiva Npcap/WinDivert, 27 regras locais, alertas `ntfy` via Tor e reversão.
* 📡 **[Integração com Roteador e Dispositivos Móveis](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles.pt)**: proteção para toda a LAN (smart TVs, celulares, consoles) e VPN móvel (WireGuard/Tailscale).
* ⚡ **[Benchmarks e Testes de Desempenho](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento.pt)**: latência de 0 ms com o cache otimista, impacto na memória (< 180 MB) e scripts de teste.
* 🚨 **[Runbook de Operações e Recuperação de Desastres](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery.pt)**: procedimentos de manutenção, rotação do Tor e playbooks de incidentes.
* 🏫 **[Redes Universitárias, VPNs e Quedas de Internet](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red.pt)**: diagnóstico profundo em Wi-Fi de campus (*eduroam*), portais cativos, colisões VPN + DNS e todos os cenários de queda.
* 🔍 **[Verificação Zero-Trust (Prove que Tudo Funciona)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias.pt)**: 8 testes negativos e destrutivos independentes comprovando aplicação no nível de pacotes.

---

## 💚 Apoiando o projeto (Revolut)

O projeto é e continuará sendo de código aberto sob a licença MIT. Se você o achar
útil, pode doar diretamente para minha conta Revolut, sem lojas, licenças
ou pedidos intermediários:

**https://revolut.me/jpscalero**

O botão **Sponsor** do GitHub usa o link declarado em
[`.github/FUNDING.yml`](.github/FUNDING.yml). Não há gateway de pagamento próprio,
carrinho nem dados de clientes: a doação acontece no Revolut e este repositório
não recebe nada.

## 🧭 Canais oficiais (tudo no GitHub)

| O quê | Onde |
|---|---|
| Código e documentação | Este repositório e [`docs/`](docs/) |
| Downloads | [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Suporte da comunidade | [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Doações | [Revolut](https://revolut.me/jpscalero) |

Não há site externo: a página inicial, a documentação técnica e
as novidades ficam no README, em `docs/` e nos releases do GitHub.

## 👤 Autor
* **jpscalero** - [GitHub](https://github.com/jpscalero)

## 📄 Licença e Políticas
* **Licença**: Licença MIT. Veja o arquivo [LICENSE](LICENSE) para mais detalhes.
* **Changelog**: Veja [CHANGELOG.md](CHANGELOG.pt.md).
* **Segurança e Relatos**: Veja [SECURITY.en.md](SECURITY.pt.md).
* **Guia de Contribuição**: Veja [CONTRIBUTING.en.md](CONTRIBUTING.pt.md).

---

## 🧭 Status e fases do projeto

| Fase | Conteúdo | Status |
|---|---|---|
| 1. Profissionalização | CI real (PowerShell, Node, config, segredos, docs), modelos de issue e PR, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Correções de produção | Failsafe de rede, ACL de `config/.env`, Node portátil com SHA256, inicializadores `.cmd`/`.vbs` e um watchdog sem loops | ✅ |
| 3. Privacidade e endurecimento | `AI_MODE`, isolamento de circuitos Tor, firewall 853/mDNS, DoH do navegador, suíte de 27 testes | ✅ |
| 4. Operações | Desinstalador com reversão, testes sem rede, `-DryRun` no instalador, perfil Docker/Linux + `nftables` | ✅ |
| 5. Independência e proteção | Unbound recursivo, perfis DNS, rotação verificada, pontes Tor, alertas opt-in, camada antiadulteração e integridade SHA256 | ✅ |

## 🔒 Privacidade do sentinela: AI_MODE

O sentinela precisa ver os domínios para detectar DGA e beaconing, e isso entra em conflito
com a promessa de privacidade. `AI_MODE` torna a troca explícita:

| Modo | O que sai da máquina | Detecção | Uso recomendado |
|---|---|---|---|
| `off` | Nada | Heurísticas locais | Privacidade máxima |
| `local` | Nada (modelo em `127.0.0.1:11434`) | Modelo local | Com GPU/RAM suficiente |
| `aggregate` *(padrão)* | Hash com salt + entropia, comprimento e TLD | Média | Uso diário |
| `full` | Domínio completo para o Gemini | Alta | Depuração |

## 🧪 Verificação

```powershell
# Full suite (requires administrator)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Sentinel unit tests (no network, no admin, no credentials)
node --test tests/

# Configuration invariants (YAML + privacy guarantees)
python tools/validate_fortress_config.py
```

> **Verificação 2026-11-28:** o heartbeat/ACL do watchdog, acesso ao manifesto, o
> item pendente de NetBIOS e a robustez dos testes DNS foram corrigidos. Resultado
> final: **23/23**. Relatório completo, causas raiz e limites de DNS em
> [docs/VERIFICACION-2026-11-28.en.md](docs/VERIFICACION-2026-11-28.pt.md).
>
> Com as regras antivazamento atuais, o DNS automático (DHCP) não resolve; o
> estado funcional é `127.0.0.1` e o failsafe o mantém lá. Não desative
> o failsafe nem abra a porta 53 sem revisar o modelo de ameaças.

## 🆘 Se algo falhar

1. **Sem Internet após uma alteração**: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Nenhuma resolução**: verifique `failsafe.log`; o modo de emergência deixa o DNS público ativo.
3. **Reverter tudo**: `scripts\uninstall_fortress.ps1` (mantém os dados, a menos que `-RemoveData` seja usado).
4. Guia completo em [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.pt.md).

## 📚 Documentação

| Documento | Conteúdo |
|---|---|
| [docs/INSTALACION-FACIL.en.md](docs/INSTALACION-FACIL.pt.md) | Instalação do zero para iniciantes |
| [docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.pt.md) | Home/Pro/Education/Enterprise, módulos e Ethernet |
| [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.pt.md) | Design e fluxo de dados |
| [docs/LIMITS.en.md](docs/LIMITS.pt.md) | O que a fortaleza NÃO protege |
| [docs/THREAT-MODEL.en.md](docs/THREAT-MODEL.pt.md) | Modelo de ameaças |
| [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.pt.md) | Falhas típicas e soluções |
| [docs/ANALYZER.en.md](docs/ANALYZER.pt.md) | Analisador em tempo real e reparos |
| [docs/ROADMAP-5.0.0.en.md](docs/ROADMAP-5.0.0.pt.md) | Roteiro completo de arquitetura (`2.2.1 → 5.0.0`) com critérios de saída |
| [docs/LINUX.en.md](docs/LINUX.pt.md) | Perfil Linux/Docker |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.pt.md) | Integração nativa do Snort 2.9.x Win64 IDS, regras locais, alertas Tor/`ntfy`, verificação em 1 clique e reversão |

---

## Atualização v2.2.9

Esta tradução é baseada na versão 2.2.3 guardada no backup local. As novidades 2.2.4–2.2.9 (instalador verificado por SHA-256/Authenticode, notificações Snort fail-closed via Tor, failsafe DNS tolerante, 55 regras Snort e 12 idiomas) estão em [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
