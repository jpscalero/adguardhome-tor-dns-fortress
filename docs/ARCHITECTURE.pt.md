# 🏛️ Arquitetura de segurança e privacidade multicamada

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Diagrama de fluxo de dados

```mermaid
flowchart TD
    subgraph Host ["💻 Host local (Windows 11)"]
        Browser["🌐 Navegador (Brave / Chrome / Firefox)"]
        Decoy["🎲 Ruído DNS de engodo (decoy_dns.js)"]
        Apps["📦 Aplicações do sistema"]

        Browser -->|Pedido UDP/TCP 0 ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Jitter do tráfego de engodo 20-55 s| AGH
        Apps -->|Pedido UDP/TCP 0 ms| AGH

        subgraph LocalDefense ["🧠 Módulos de defesa local"]
            Centinela["🤖 Sentinela IA (ai_dns_guard.js)<br/>• Entropia DGA de Shannon<br/>• Deteção de beacons C2<br/>• Injeção de regras NXDOMAIN"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Varrimentos Nmap, SSH, RDP<br/>• Fugas DNS/DoT, WPAD, mDNS"]
            Watchdog["🐕 Watchdog autorreparador (watchdog.ps1)<br/>• Monitorização de serviços (Tor, AGH, GDPI, SnortIDS)<br/>• Arbitragem da porta 53"]
            Cache["⚡ Cache RAM otimista<br/>• 32 MB de RAM (~100k registos)<br/>• TTL otimista 1 min - 24 h"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Monitoriza e repara automaticamente| AGH
        Watchdog -.->|Monitoriza e repara automaticamente| TorProxy
        Watchdog -.->|Monitoriza e repara automaticamente| GDPI
        Watchdog -.->|Monitoriza e repara automaticamente| Snort
        Snort -->|Avisos DPAPI via SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Camada anti-inspeção (espaço do kernel)"]
        GDPI["⚡ GoodbyeDPI (WinDivert64.sys)<br/>• Segmentação TCP de pacotes SNI<br/>• Cabeçalho Host falso<br/>• Ofuscação SNI"]
    end

    subgraph AnonymityLayer ["🧅 Camada de anonimização (rede Tor)"]
        DoHBridge["🔌 Ponte DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Gateway Tor SOCKS5 (127.0.0.1:9050)"]
        OnionDNS["🧅 Resolvedor DNS nativo Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Rede externa (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 primário + Cloudflare reserva via Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare)<br/>• EDNS0 Padding + DNSSEC validado"]
        OnionNet["🧅 Rede Tor (serviços ocultos .onion)"]
    end

    AGH -->|Loopback DNS 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Pedidos .onion| OnionDNS
    TorProxy -->|Túnel encriptado de 3 saltos| Resolvers
    OnionDNS --> OnionNet
```

---

## Princípios fundamentais do desenho

### 1. Resistência a fugas (política zero fuga)
* **EDNS Client Subnet (ECS) desativado**: nem a sua IP pública nem a sub-rede do seu ISP são transmitidas nos cabeçalhos DNS aos servidores de destino.
* **Bloqueio AAAA forçado**: em ambientes onde o fornecedor ou a VPN não tem túnel IPv6 completo, os pedidos IPv6 são cancelados de imediato para evitar contornar consultas DNS não encaminhadas.
* **Refuse ANY**: os pedidos do tipo `ANY` são recusados automaticamente para evitar amplificação DNS e reconhecimento de infraestrutura.

### 2. Anonimização por vários saltos
* Nenhum resolvedor DNS upstream conhece a IP real do utilizador. Todos os pacotes DoH passam pelo circuito Tor (3 saltos: Entry Guard -> Middle Relay -> Exit Relay).
* As consultas a servidores suíços e austríacos correm em modo **Paralelo competitivo** (`parallel`), aceitando a resposta verificada criptograficamente mais rápida (DNSSEC).

### 3. Evasão de inspeção profunda (anti-DPI)
* O **GoodbyeDPI** trabalha ao nível do pacote no núcleo do Windows através do `WinDivert`. Fragmenta o handshake TLS inicial e injeta pacotes SNI desfasados para neutralizar qualquer firewall estatal, empresarial ou de ISP que tente registar as consultas ou bloquear sites.

### 4. Inteligência artificial sentinela e tráfego de engodo
* **`ai_dns_guard.js`**: inspeciona continuamente o registo de consultas em memória. Calcula a entropia de Shannon para detetar domínios DGA (típicos de malware) e analisa o desvio padrão dos intervalos temporais para neutralizar beacons periódicos de cavalos de Troia C2.
* **`decoy_dns.js`**: envia periodicamente consultas a domínios académicos, culturais e de código aberto com jitter aleatório para frustrar a análise de perfis de navegação e a correlação temporal do tráfego.

---

## Perfil recursivo próprio (fase 5)

O perfil predefinido (`tor`) usa uma ponte local para que o AdGuard Home não abra
ligações DNS diretas:

```text
Aplicação -> 127.0.0.1:53 (AdGuard Home)
          -> 127.0.0.1:5336 (doh-tor-bridge.js)
          -> 127.0.0.1:9050 (Tor SOCKS5)
          -> 9.9.9.9:443 (Quad9 DoH primário) / 1.1.1.1:443 (reserva)
```

* O `http_proxy` só cobre o cliente HTTP do AdGuard (listas, atualizações); o
  `dnsproxy` não aceita `socks5://` nos upstreams. É a ponte que fala com o Tor;
  o AdGuard só usa loopback.
* A ponte valida o certificado TLS (`dns.quad9.net` / `cloudflare-dns.com`),
  reenvia o bit DO, adiciona *EDNS0 Padding* RFC 8467 e não resolve nomes fora do
  Tor. O `.onion` fica em `127.0.0.1:5350`.
* Sem reserva direta: se a ponte cair, o DNS falha fechado. O watchdog e a tarefa
  `AdGuardHome_Fortress_DoHBridge` voltam a lançá-la.

O perfil `privacy` fecha a dependência da Quad9:

```text
Aplicação -> 127.0.0.1:53 (AdGuard Home)
          -> 127.0.0.1:5335 (Unbound recursivo)
          -> raiz DNS -> TLD -> autoritativo
```

* O **Unbound** escuta só em loopback, valida DNSSEC desde a raiz, aplica qname
  minimisation e não escreve registo de consultas.
* **Sem terceiros**: nenhum resolvedor intermédio vê o padrão; só os servidores
  autoritativos de cada domínio, o que faz parte da resolução normal da Internet.
* **Custo**: mais latência em cache fria (várias consultas por nome novo) e
  dependência da saída 53/UDP. A cache do AdGuard Home continua a absorver as
  consultas repetidas.
* **Comutação**: `scripts/apply-dns-profile.ps1` reescreve só o bloco
  `FORTRESS-UPSTREAM`, valida com `AdGuardHome.exe --check-config` e reverte se
  algo falhar. `-Profile tor` volta à ponte DoH; `-Profile privacy` usa o Unbound
  em 5335.

## Camada anti-manipulação

A fortaleza assume que o computador pode ser comprometido por malware oportunista,
não por um atacante com controlo total do núcleo:

| Controlo | Script | Efeito |
|---|---|---|
| ACL só de leitura | `protect-fortress.ps1` | Os utilizadores não escrevem scripts, lançadores nem configuração |
| Recuperação de serviços | `protect-fortress.ps1` | `sc failure` reinicia AdGuardHome, tor, GoodbyeDPI e unbound |
| Watchdog com repetição | `install_fortress.ps1` | Se o matarem, o Agendador relança-o em ≤ 5 min |
| Guardião | `watchdog-guard.ps1` | A cada 10 min repara heartbeat, serviços, regras e hashes |
| Integridade | `integrity-check.ps1` | Manifesto SHA256 e cópia base restaurável |
| Firewall de entrada | `protect-fortress.ps1` | Painel, SOCKS, controlo, DNSPort e Unbound fechados ao exterior |

Nenhum controlo local trava um administrador malicioso com acesso físico; o que
fazem é fechar as vias triviais e deixar rasto em `guard.log`.


## Endurecimento de rede e Tor (2.1.0)

| Componente | Script | Função e salvaguardas |
|---|---|---|
| Pontes Tor assistidas | `scripts/tor-bridges.ps1` | Lê `ControlPort 9051` (migrável com `-EnsureControl`) ou falhas de saída persistentes (`firstFailureAt`); aplica `snowflake`/`obfs4` só após `tor.exe --verify-config` e cópia `.bak-bridges-*`. |
| Rotação verificada | `scripts/rotate-upstream.ps1` | Testa resolução e bit DNSSEC `AD` em `5336`/`5350`/`5335` (limitado a `5335` em `privacy`), valida invariantes YAML + `--check-config` e reverte se a porta `53` falhar. Opt-in (`UPSTREAM_ROTATION=1`). |
| Alertas externos opt-in | `scripts/fortress-alerts.ps1` | Envia só equipamento, nível, código, mensagem fixa e hora UTC por `ntfy` (`https://` ou loopback) ou Telegram (TLS 1.2+), com rate-limit `ALERT_MIN_INTERVAL`. Sem consultas DNS. |
| Anti-fuga Linux | `scripts/linux/nftables-fortress.sh` | Tabela isolada `inet fortress` com UID numérico do Tor (`--tor-uid N`), `--dry-run` e `--check` (`nft --check -f`), sem editar `/etc/nftables.conf` automaticamente. |

## IDS de rede passivo (Snort 2.9.x Win64)

Como camada opcional de visibilidade perimetral no Windows 11
(`scripts/setup-snort.ps1`), o **Snort 2.9.x Win64** captura em modo passivo na
interface física LAN através do **Npcap** (`LoopbackSupport=1`), sem conflito com
o `WinDivert` (GoodbyeDPI) e sem tocar na porta `53`:

- **Regras locais (`config/local.rules`, 27 regras `SID 1000001`–`1000081`)**:
  detetam acesso a domínios monitorizados, pings ICMP na LAN, scans Nmap
  (SYN/FIN/XMAS/NULL/Payload), tentativas SSH (`:22`) e RDP (`:3389`), fugas DNS
  (`:53`) ou DoT (`:853`) fora do AdGuard/Tor, tráfego de descoberta local
  (mDNS/LLMNR/NBT-NS) e ataques WPAD.
- **Persistência e rotação**: serviço `SnortIDS` via NSSM
  (`AppDirectory=C:\Snort\bin`, dependência `npcap`), supervisionado pelo
  `watchdog.ps1` e rodado automaticamente com `scripts/snort-logrotate.ps1`.
- **Notificações push privadas (`scripts/snort-notify.ps1`)**: vigia
  `C:\Snort\log\alert.ids` como conta de privilégio mínimo (`S-1-5-19`), protege
  o URL/token `ntfy` de alta entropia com **DPAPI** do Windows
  (`C:\Snort\etc\notify.env`), limpa IPs internas IPv4/IPv6, aplica *rate-limit*
  com agrupamento de rajadas e envia preferencialmente por Tor SOCKS5
  (`127.0.0.1:9050`).
- **Verificação e reversão**: `COMPROBAR_SNORT.cmd` / `verify_snort.ps1` e
  `revert_snort.ps1` (detalhes em
  [SNORT_WINDOWS_INTEGRATION.pt.md](../SNORT_WINDOWS_INTEGRATION.pt.md)).
