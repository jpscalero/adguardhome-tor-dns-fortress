# 🛡️ AdGuard Home + Fortaleza de Privacidade Tor DNS

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **começa com:** se for a sua primeira vez, utilize [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): baixar AdGuard Home, Tor e GoodbyeDPI com verificação SHA-256, criar seu usuário do painel sem exibir senhas na linha de comando e aplicar a fortaleza em um único passo. Guia: [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.pt.md).

> **Versão atual: 2.2.10**- encerramento da auditoria: corrigir `asistente-adguard.ps1` (Panel password foi escrito vazio no `PANEL-CREDENCIALES.txt` e agora está claro da memória após um `icacls` verificado), válido o ACL do arquivo de tempo `.curlcfg` do `snort-notify.ps1` com ASIs reais (`S-1-5-32-544` e `S-1-5-18` / `S-1-5-19`) e exclui `node_modules` / `dist` em `lint:ps` e PSSA, acrescenta pausa interativa para `test_fortress.ps1` Harden. `check-i18n.py` e tradução completa da documentação e do Wiki para**12 idiomas**. Mantém 2.2.9 (notificar falha, instalador SHA-256 / Authenticode, tolerância, 55 regras e mutex Snort).

> [!IMPORTANT]
> **Duas versões independentes.**O DNS (AdGuard Home + Tor + Unbound + GoodbyeDPI) é publicado neste repositório.**Snort ids**tem seu próprio repositório e lançamento: [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress). Snort opera apenas  (autônomo, sem AdGuard / Tor / GoodbyeDPI) ou**com A Fortaleza** (junta com ntfy via Tor). O modo é detectado automaticamente. Aqui o Snort continua integrado com o `INSTALAR-TODO.cmd` e com o lançamento do DNS Fortaleza.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Máxima Privacidade e Arquitetura Anti-Censura para Windows 11 / 10:**
> Servidor DNS local **AdGuard Home**Ultra-armazenado, 100% canalizado através**Tor SOCKS5**com evasão**GoodbyeDPI**, sentinela**A em tempo real**,**água do mar**e**cão de relógio autorreparável**.

> [!TIP]
> 🔰 **Você nunca usou GitHub ou PowerShell?**
>
> Siga o Guia de Instalação Fácil **[para iniciantes](docs/INSTALACION-FACIL.pt.md)**.
> Baixe o ZIP, descompre-os em qualquer lugar e clique duas vezes
> `INSTALAR-TODO.cmd`. Baixe AdGuard Home, Tor e GoodbyeDPI, crie seu usuário
> do painel e deixar tudo funcionando. O snort é opcional. Não há necessidade de saber
> programa.

---

## Diagrama de Arquitetura 🏛️

> 📖 *Para o modelo de ameaça detalhado e design de segurança formal, verifique com [docs/ARCHITECTURE.md](docs/ARCHITECTURE.pt.md) e [Wiki Oficial](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos).*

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

## ✨ Principais Características

| Módulo | Função e Benefício |
| :--- | :--- |
| **🧅 Túnel Tor SOCKS5 Integral** | AdGuard Home não fala com a Internet: usar o DNSPort de Tor `127.0.0.1:5350` (recomendado) ou a ponte local `127.0.0.1:5336` como um rio acima. Seu IPA não vê os domínios ou o resolvedor. |
| **📈 analisador em tempo real** | `fortress-analyzer.ps1` verifica a cada minuto serviços, DNS UDP / TCP, Tor, adaptadores, regras anti-escape, CPU / RAM / disco e vazamentos diretos. Reformas de serviços, DNS, firewall e upstream após dois bugs Reiniciar o AdGuard. Estado em `data/analyzer-state.json` e eventos em `data/analyzer-events.jsonl`. |
| **🌍 DoH Quad9 + Cloudfrare usando Tor** | A ponte usa o Quad9 Primário (`9.9.9.9` / `149.112.112.112`) com encosto Cloudflare (`1.1.1.1` / `1.0.0.1`), com um certificado TLS válido, adiciona *EDNS0 pavimentação* RFC 8467 e envia o bit DO (configurado com `DOH_UPSTREAMS`). |
| **⚡ Optimista de Alta Velocidade Caché** | 32 MB RAM para mais de 100.000 domínios. Respostas instantâneas em 0 ms para domínios recorrentes, refrescantes em background sem latência do usuário. |
| **🛡️ DPI (GoodbyeDPI)** | Segmentação de nível de segurança de pacotes TCP e efusão SNI para evitar firewalls governamentais, monitoramento profundo de IPS e censura. |
| **🛠️ porta de solução nativa 53 Windows 11** | Inclui um script de arbitragem que neutraliza o sequestro do `0.0.0.0:53 UDP` pelo serviço `SharedAccess` (ICS / Hyper-V Padrão Switch). |
| **🤖 Sentinel AI em tempo real** | Node.js script que analisa o log de consulta ao vivo, calcula a entropia de Shannon (detecção de malware DGA) e monitora balizas C2 regulares. |
| **🎲 Seat Traffic Generator (Decoy)** | Injetar ruído estatístico e consultas de jitter aleatório para sites neutros e acadêmicos para quebrar o perfil dos hábitos de navegação. |
| **🐕 Cão de Guarda Relatável** | Um serviço de monitoramento de fundo monitorando o status de Tor, AdGuard Home e GoodbyeDPI e reiniciando-os automaticamente com falha. |
| **🌱 Advogado (Unbound)** | Perfil do `privacy`: resolve-se a partir da raiz com validação DNSSEC local, sem delegado para Quad9 / Cloudflare. Nenhum terceiro vê o padrão de consultas. |
| **🔐 placa anti-manuseio** | Um ACL somente leitura, recuperação automática de serviço, cão de relógio com repetir a cada 5 min, assistir a cada 10 min e sinal SHA256 dos scripts. |
| **🕵️ privacidade do navegador** | Firefox com uma impressão digital uniforme (fuso horário UTC, idioma en-US) e cookies isolados Chrome / Edge sem cookies de terceiros ou WebRTC direto. |
| Protocolos **🔗 Local** | Desativa LLMNR, NetBIOS sobre TCP / IP, WPAD e SMBv1 (servidor e cliente), envenenamento de nome de fechamento e retransmissão NTLM na LAN. Reversível com `-Undo`. |
| **🪟 Windows** Editar Perfis | Ele detecta Home, Pro, Educação ou Enterprise e aplica apenas o endurecimento que esta edição suporta sem quebrar o núcleo DNS / Tor. |
| **🔎 Snort 2.9.x Win64 IDS (opcional)**| monitoração passiva da rede `C:\Snort` faixa Npcap coexistindo com WinDivert (`scripts/setup-snort.ps1`),**55 regras locais** (`config/local.rules`), empurrar `ntfy` ponta usando Tor (`scripts/snort-notify.ps1`), gerente de console (`GESTOR_SNORT.cmd`), 1 clique (`COMPROBAR_SNORT.cmd`) e Reversão (`revert_snort.ps1`). Também como um projeto independente e lançamento: [Snort Fortress](https://github.com/jpscalero/snort-fortress) (autônomo e conjunto). |

---

## 🪟 Edit Compatibilidade do Windows e Ethernet

O instalador detecta a edição real do sistema e adapta o endurecimento:

| Editar | Perfil | O que adicionar ao núcleo |
|---|---|---|
| **Home** | Basic | Apenas DNS / Tor / firewall / falha / olhar núcleo do cão. |
| **Pro** | Avançado | Registro Firewall, DNS Registro de clientes, auditoria Defer (ASR / NP / CFA), Controle de aplicativos, BitLocker e Hyper-V / Sandbox em leitura. |
| **Educação** | Educação | Tudo sobre Pro plus AppLocker, Creative Guard e Application Guard na leitura. |
| **Enterprise** | Empresa | Tudo sobre Educação e o relatório consolidado `edition-hardening.report.json`. |

Os comandos reais da edição: um computador doméstico não pode executar módulos Pro,
Educação ou Empresa e Pro não pode executar os da Educação / Empresa, ou
mesmo forçando `-Edition` à mão (cortes de perfil e alertas).

**Você trabalha para Ethernet e WiFi?** Sim. O instalador e correção Failsecure
IPv4 `127.0.0.1` para todos os adaptadores não-loopback com IP, incluindo WiFi,
virtual e desconectado. IPv6 `::1` também se aplica quando a pilha IPv6 é
autorizado nesta equipa é desativado pela política
(`DisabledComponents=255`), então não há endereço IPv6 para configurar e não há
O protocolo está a vazar. O firewall bloqueia por porta (não por interface) e
AdGuard / Tor ouvir em loopback. Verificar casos especiais
como VPN que impõem seus DNS, redes IPv6 somente ou portais cativos. A matriz
completo, comandos de verificação e esses casos estão em
Alterações **[docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.pt.md)** e DNS
IPv4 / IPv6 em **[docs/DNS-ALL-INTERFACES-2026-11-28.md](docs/DNS-ALL-INTERFACES-2026-11-28.pt.md)**.

---

## 🚀 Implantação Rápida (1 clique)

> 🔰 **É a sua primeira vez?**Use**[Easy Installation Guide](docs/INSTALACION-FACIL.pt.md)**.
> Baixe o ZIP, descompre-os em qualquer lugar e clique duas vezes
> `INSTALAR-TODO.cmd`. AdGuard Home, Tor e GoodbyeDPI
> criar seu usuário do painel e deixar tudo funcionando. O snort é opcional.

### Instalação em uma etapa (recomendado, Windows)

1. Baixe o repositório com o código **→ Baixe o ZIP** e descompre-o.
2. Clique duas vezes em `INSTALAR-TODO.cmd` e aceite o aviso do Windows.
3. Espera. No final você verá o Painel, o usuário `admin` e o caminho do arquivo
com a senha (`C:\AdGuardHome\PANEL-CREDENCIALES.txt`).

O instalador baixa programas de suas páginas oficiais, completar seu
Assistente AdGuard Home para API (sem navegador) e pergunte se você quer Snort.
A senha nunca é escrita nos logs de instalação.

### Instalação manual (avançada)

1. Instale AdGuard Home no `C:\AdGuardHome` e crie seu usuário como seu assistente.
2. Unzip Tor em `C:\Tor` e, opcionalmente, GoodbyeDPI em `C:\GoodbyeDPI`.
3. Clique duas vezes em `INSTALAR.cmd` e siga as instruções.

Para verificar o estado a qualquer momento, clique duas vezes em `COMPROBAR.cmd`.
Para desfazer as alterações, clique duas vezes em `DESINSTALAR.cmd`.

### Requerimento
1. **Windows 11 ou 10 (64 bits)** com PowerShell 5.1 ou PowerShell 7 +.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) instalado ou descompilado em `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) instalado como serviço (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) instalado como serviço (`service_install_russia_blacklist.cmd` ou similar).
5. [Node.js](https://nodejs.org/) (opcional, mas recomendado para o AI Sentinel e tráfego chique).

### Instalação automatizada

> **Em um novo computador**, use `INSTALAR.cmd` (ou guia fácil): este instalador
> avançado assume que AdGuard Home já tem um administrador criado em seu
> Assistente e não gera o hash de senha por si só.

Abra uma consola PowerShell como Administrador  e execute:

```powershell
# Clonar o descargar el repositorio
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Ejecutar el instalador automatizado
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

O instalador:
* Neutraliza o sequestro da porta 53 no Windows 11.
* Atribuir AdGuard Home exclusivamente a `127.0.0.1:53` (e `::1:53` se IPv6 estiver activo).
* Copie o modelo de configuração protegido `AdGuardHome.template.yaml` se não existir nenhuma configuração anterior.
* Configure todos os adaptadores não-loopback com IP para `127.0.0.1` adicione `::1` somente se a pilha IPv6 estiver ativada.
* Detecta o Windows Home / Pro / Educação / Empresa e aplica o endurecimento que permite cada problema.
* Aplicar o perfil DNS escolhido (`-Profile tor|speed|censorship|privacy`) `tor` busca a ponte DoH / Tor e `privacy` implementa Unbound recorrente.
* Unifique a impressão digital do navegador e isole cookies (`harden-browser-privacy.ps1`).
* Adapta-se a LLMNR, NetBIOS em TCP/IP, WPAD e SMBv1 (`harden-network-protocols.ps1`).
* Scripts, serviços e tarefas anti-manuseamento do Blinda (`protect-fortress.ps1`).
* Ele procura o cão de guarda com uma repetição a cada 5 minutos, seu analisador a cada minuto e seu guardião a cada 10 minutos.
* Ele executa o conjunto de monitoramento de 28 verificações (e opcionalmente integra Snort ids com `-IncludeSnort` ou `scripts\setup-snort.ps1`).

Perfil recursivo próprio (opcional, recomendado para máxima privacidade):

```powershell
# El ZIP oficial de Unbound se descarga aparte y se verifica su SHA256
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Volver al perfil DoH sobre Tor (puente local 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

O instalador também aceita `-Profile tor|speed|privacy|censorship` se você escolher
`privacy` sem Unbound, notificar e utilizar `tor`.

---

## Monitorização e Diagnóstico do 🧪

Para verificar a qualquer momento que a fortaleza está a funcionar a 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Resultado esperado:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Avanzado
   Hardening de edicion: 7 modulo(s), 0 aviso(s)

[1] Puerto 53 UDP vinculado exclusivamente a AdGuard Home... OK
[2] Túnel Tor SOCKS5 en escucha y salida anónima (127.0.0.1:9050)... OK
[3] Puerto DNS nativo de Tor en escucha (UDP 127.0.0.1:5350)... OK
[4] Resolución DNS local en 127.0.0.1:53 (github.com)... (159ms) OK
[5] Resolución nativa de dominios Tor .onion (Virtual IP 10.x.x.x)... OK
[6] Bloqueo activo de telemetría y dominios de riesgo (NXDOMAIN)... OK
[7] Servicio GoodbyeDPI (Anti-DPI / WinDivert)... OK
[8] Centinela AI de detección DGA/C2 (ai_dns_guard.js)... OK
[9] Generador de tráfico señuelo anti-fingerprinting (decoy_dns.js)... OK
[10] Neutralización de secuestro de puerto 53 (SharedAccess/ICS)... OK
[11] Permisos de config\.env restringidos (sin Usuarios/AppContainer)... OK
[12] Reglas anti-fuga DoT 853 y mDNS 5353 activas... OK
[13] Heartbeat del watchdog reciente (< 120 s)... OK
[14] Tarea programada del failsafe registrada... OK
[15] DoH del navegador desactivado por politica (Chrome/Edge)... OK
[16] Integridad del binario de AdGuardHome (hash registrado)... OK
[17] DNS real de Windows apunta a la fortaleza en IPv4 (IPv6 ::1 si está habilitado)... OK
[18] Perfil DNS activo (puente DoH/Tor o Unbound)... OK
[19] Watchdog con repeticion y guardian anti-manipulacion registrados... OK
[20] Directorio protegido y servicios con recuperacion automatica... OK
[21] Integridad de scripts y puertos sensibles cerrados al exterior... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 desactivados (red local)... OK
[23] Upstream DNS seguro y AdGuard sin conexiones DNS directas... OK
[24] Perfil privacy sin resolutor de terceros en la ruta... OK
[25] Alertas externas opt-in (ntfy/Telegram) sin datos de consultas... OK
[26] Tor con salida directa o puentes obfs4/snowflake... OK
[27] Rotacion de upstreams verificada sin deriva... OK
[28] Endurecimiento v2.2 (ControlPort con auth, DoQ 853/UDP, IPs DoH)... OK

==========================================================
   ✅ TODAS LAS PRUEBAS SUPERADAS (28/28): FORTALEZA 100% ACTIVA
==========================================================
```

Para verificar também **Snort IDS** em 1 clique: duplo- clique em `COMPROBAR_SNORT.cmd` (ou `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

Para gerenciar o Snort com um menu guiado (status, alertas, regras, configuração, verificação, serviço, rotação, notificações, integridade, relatório e tarefas): duplo- clique em `GESTOR_SNORT.cmd` (ou `powershell -ExecutionPolicy Bypass -File snort-manager.ps1 -Opcion 1`).

Para verificar independentemente (sem depender apenas de seus próprios scripts) que não há vazamentos, blocos simulados ou desencaminhar cache - testes negativos contra `8.8.8.8` / `853`, DNSSEC quebrado `dnssec-failed.org`, saída IP atual Tor, `alert.ids` ao vivo e integridade SHA-256 -, verifique [docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.pt.md).

---

## 📈 Analisador em tempo real

O instalador registra `AdGuardHome_Fortress_Analyzer`, que executa um ciclo
a cada minuto. O analisador verifica os serviços `AdGuardHome`, `tor` e
`GoodbyeDPI`, DNS real por UDP e TCP, DNSPort 5350, ponte 5336 apenas
Se o YAML os usa, adaptadores, regras anti-vazamento, Heartbeat, CPU,
RAM e disco. Se alguma coisa falhar, iniciar serviços, reaplicar `127.0.0.1`,
Reactiva as regras e, se o conjunto bridge não responder, mas 5350 faz, altera o
A montante para `127.0.0.1:5350`. Depois de duas anomalias DNS reiniciar o AdGuard com
Arrefecer.

```powershell
# Una pasada manual (la tarea ya lo hace cada minuto)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Estado, eventos y log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Os alertas estão registados no `data/analyzer-events.jsonl` e no `analyzer.log`.
opcionalmente (opt-in) você pode ligar avisos externos por `ntfy` ou Telegram.
Detalhes e limites na [docs/ANALYZER.md](docs/ANALYZER.pt.md).

## 🔎 Notícias de 2.2.4 - instalação em um passo para iniciantes

- **`INSTALAR-TODO.cmd` (`scripts/instalar-todo.ps1`)**: um duplo-clique de download AdGuard Home, Tor Expert Bundle e GoodbyeDPI de suas páginas oficiais, completa AdGuard Home API Wizard, aplicar a fortaleza, instalar os serviços e verificar o resultado. O Snort é opcional e ela está a pensar no final.
- **Downloads automáticos e credenciais (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: baixar e remover os componentes de um formulário idempowerful (`-SoloLista`, `-Force`) e criar o usuário e senha do Painel por `/control/install/configure`, sem um navegador.
- **Senha fora dos registos**: `instalar-todo.log` não contém mais a senha do Painel. Apenas é armazenado em `C:\AdGuardHome\PANEL-CREDENCIALES.txt` e `config\.env`.
- **`LEEME-PRIMERO.txt`** com 4 etapas de instalação dentro do pacote.

## 🔎 Notícias de 2.2.8 - `test_fortress.ps1` sem Administrador

- **Teste de autoelevação (`scripts/test_fortress.ps1`)**: se não for executado como administrador, é relançado em uma janela elevada com UAC (`-NoExit` para preservar o resultado) e termina com código 1. se o UAC for cancelado, explique como executá-lo (`COMPROBAR.cmd` ou PowerShell como Administrador).
- **Sem permissão falsa**: anteriormente, o ACL do `C:\AdGuardHome` provocou "Acesso Rejeitado" nos cheques 14, 16, 20, 21 e 23 (21 / 28) mesmo que o equipamento estivesse correto. Check 16 usa `$env:FORTRESS_DIR` (por padrão `C:\AdGuardHome`) e `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`.
- **Verificação**: `test_fortress.ps1` 28 / 28 em alta, `integrity-check.ps1 -Verify` 49 arquivos inalterados e variedade regenerada (`-Create`). Detalhe em `CHANGELOG.md` e `AUDITORIA.md` H8.

## 🔎 Notícias de 2.2.7 - Snort mais forte e gerente completo

-  **55 regras locais (`config/local.rules`, `extras/snort/local.rules`)**: 23 novas regras (`SID 1000090` – `1000112`) contra força bruta SSH / RDP, scanners ICMP e inundação, remota de fora da LAN, Telnet / FTP / SMB / RDP / VNC / SSDP para a Internet, backdoor / portas C2 (`1337, 4444, 4445, 6667, 31337`), elevada extração de ICMP, agentes do utilizador (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) e downloads `.exe` / `.ps1` / `.bat` por HTTP.
- **menos falso positivo**: `HOME_NET` inclui `224.0.0.0/4` multicast local O SSDP LAN / UPnP (`239.255.255.250:1900`) pára de marcar `1000100`. Todos os novos DIIs têm `event_filter` por origem (60 ou 120 s).
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)** programa de console com 12 opções (status, alertas, regras e busca por SID, configuração, verificação, serviço, rotação, notificações ntfy, integridade, relatório completo, tarefas e ajuda detalhada) e modo direto `-Opcion N` para automação.
- **controlo a quente**: `snort -T` com 55 regras, tiro real de `1000090`, `1000101`, `1000105` e `1000110`, gerente testado e `verify_snort.ps1` 28 / 28.

## 🔎 Notícias de 2.2.3 - Snort 2.9.x Win64 IDS nativo

- **Automatizado (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: Snort 2.9.x configurar Win64 em modo passivo no adaptador LAN físico via**Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), coexistindo com `WinDivert` (GoodbyeDPI) sem interferir com a porta `53`.
- **27 regras locais (`SID 1000001` – `1000081`)**: eles detectam domínios monitorados, pings CRI em LAN, varreduras Nmap (SYN / FIN / XMas / NULL / Payload), SSH (`:22`) e RDP (`:3389`), DNS / DoT fora de AdGuard / Tor tráfego mDNS / LLMNR / NBT-NS e ataques WPAD.
- **serviço persistente, push DPAPI / Tor e rotação (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: NSSM `SnortIDS` serviço, monitoramento automático no cão de guarda, `alert.ids` rotação e `ntfy` informação com DPAPI cifrar via Tor SOCKS5 (`127.0.0.1:9050`) com *limitação da taxa* e higienização interna IP.
- **1- clique e versão clara**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) e `revert_snort.ps1`. Um guia completo para [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.pt.md).

```powershell
# Simular e instalar Snort IDS integrado con The Fortress (Administrador)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Comprobar Snort + The Fortress o revertir solo Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ Novo 2.2.0 - Cadeia Criptográfica e de Abastecimento

- **Bridge DoH / Tor sem impressão + *EDNS0 pavimentação* (`scripts/doh-tor-bridge.js`)**: remove o `User-Agent` exclusivo, preenche pacotes DNS com 128 bytes (RFC 8467) e gira circuitos SOCKS5 a cada 10 minutos com `IsolateSOCKSAuth`.
- **Control `9051` autenticado (`CookieAuthentication 1`)**: bloquear consultas locais não privilegiadas para Tor enquanto `watchdog.ps1` e `tor-bridges.ps1` autenticar automaticamente por cookie / senha.
- **Antibypass DoQ (`853/UDP`) e público DoH (`443`)**: Regras coordenadas no Windows Firewall e `nftables` (e temporariamente desactivadas pelo `failsafe-dns.ps1` em caso de emergência).
- **`.env` Secrets with Windows DPAPI (`scripts/protect-env-secrets.ps1`)** and `ai_dns_guard.js` to Gemini consultions roted by Tor SOCKS5 (`AI_USE_TOR=1`, *failed-closed*).
- **Integridade Authenticode + CI /**Libertação blindada: validação de assinatura em binários críticos, ações definidas por imutáveis SHA,**CodeQL**JS e**SLSA Provenance** em versões.

```powershell
# Ver estado o cifrar secretos de config\.env con Windows DPAPI (como Administrador)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ Notícias de 2.1.0 - Carregamento de Rede e Tor

- **Puente Tor assistido (`scripts/tor-bridges.ps1`)**: detecta bloqueio de tor
`ControlPort 9051` (migração impotente com `-EnsureControl`) ou anomalias
e aplicar `snowflake` ou `obfs4` após validação com
`tor.exe --verify-config` e `.bak-bridges-*` copiam. Reversível com `-Undo`.
- **Upstream Aposentadoria (`scripts/rotate-upstream.ps1`)** verificado: Ensaio
resolução e DNSSEC (bit) `AD`) `127.0.0.1:5336`, `127.0.0.1:5350` e
`127.0.0.1:5335` antes de mudar a procura `UPSTREAM_ROTATION=1` em
`config/.env` (tarefa diária `AdGuardHome_Fortress_UpstreamRotate` às 04: 00),
YAML + `--check-config` válido inalterado e reiniciado automaticamente se Falhou
Após a passagem da porta 53.
- **Opt-in exterior (`scripts/fortress-alerts.ps1`)**: notificar sobre `ntfy`
(`https://` ou `http://127.0.0.1` / `localhost`) ou Telegrama (TLS 1,2 +) se
O oleoduto cai ou o Failsafe entra em emergência. Basta enviar equipamento, nível,
código, definir mensagem e hora UTC (nunca domínios ou perguntas) com
Frequência `ALERT_MIN_INTERVAL`.
- **Vazamento anti- Linux com `nftables` (`scripts/linux/nftables-fortress.sh`)**:
`inet fortress` com UID Tor Numérica (`--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` e `--status`.

Teclas opcionais adicionadas ao `config/.env` (migradas automaticamente por
instalador sem sobrescrever os valores existentes: `UPSTREAM_ROTATION`,
`UPSTREAM_CANDIDATES`, `ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`,
`TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` e `ALERT_MIN_INTERVAL`.

```powershell
# Diagnóstico de puentes Tor y validación del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Verificación / simulación de rotación de upstreams (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Estado de alertas externas opt-in
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ Riscos e limites operacionais conhecidos

Antes de implantar a fortaleza em ambientes de produção ou playstations diários, ter em conta os seguintes aspectos técnicos:

1. **Impacto de GoodbyeDPI / WinDivert em Antique e EDRs**:
   - GoodbyeDPI utiliza o controlador de filtragem de pacotes [WinDivert](https://reqrypt.org/windivert.html).
   - Alguns sistemas modernos de jogos de vídeo anti-armadilha (por exemplo. *Vandard*, *Easy Anti-Cheat*, *BattlEye*) ou soluções corporativas de EDR podem detectar a presença ou injeção de pacotes WinDivert como uma atividade anormal ou conflito de ganchos. Se você experimentar incompatibilidades, você pode pausar ou desinstalar o serviço GoodbyeDPI sem afetar a resolução DNS local por Tor.
2. **Latência inicial da resolução DNS por Tor**:
   - As consultas DNS passando pelos três saltos da rede Tor experimentam uma latência típica entre **200 ms e 800 ms** na primeira consulta (cache miss).
   - No entanto, com o **Caché Optimist na RAM**(32 MB / 100.000 + logs), as consultas de domínio pós-comum são resolvidas instantaneamente na**0 ms**, refrescante ao fundo sem penalizar a experiência de navegação do usuário.
3. **TLDS de alto risco (`.zip`, `.mov`, etc.)** bloqueio preventivo:
   - A configuração padrão bloqueia domínios usando TLDS muitas vezes associados a campanhas de suplantação de extensão de arquivo (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream`, etc.). Se você tem que ter acesso a algum site corporativo legítimo sob estes TLDs, você pode adicionar uma regra de exceção ao `Filtros -> Reglas personalizadas` no AdGuard Home (ej: `@@||ejemplo.zip^`).
4. **Universidade e redes corporativas, portais cativos e VPNs**:
   - No campus ou empresas, o Failsecure vê o porto local `127.0.0.1:53` vivo e mantém um porta `53` externa barrada enquanto um *Split-DNS* ou um *Kill-Switch* com WFP e com `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Veja o diagnóstico detalhado e como viver ou parar com [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.pt.md#uso-em-universidades-locais-de-trabalho-e-com-vpn) de forma limpa.

---

## Estrutura do repositório 📁

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Configuración maestra blindada de AdGuard Home
│   ├── torrc.template                # Configuración endurecida del servicio Tor
│   ├── unbound.conf.template         # Resolutor recursivo: solo loopback + DNSSEC
│   ├── snort.conf.template           # Plantilla pasiva Snort 2.9.x Win64 (checksum_mode: none)
│   ├── local.rules                   # 55 reglas locales IDS (fuerza bruta, escaneos, fugas DNS, WPAD, descargas)
│   └── .env.example                 # Variables de entorno y credenciales de ejemplo
├── scripts/
│   ├── install_fortress.ps1         # Instalador automatizado para Windows 11/10
│   ├── test_fortress.ps1            # Suite de comprobación de salud y diagnósticos
│   ├── watchdog.ps1                 # Watchdog de supervisión y autorrecuperación (incluye SnortIDS)
│   ├── setup-snort.ps1              # Integración pasiva de Snort 2.9.x Win64 + Npcap + NSSM
│   ├── snort-notify.ps1             # Watcher push ntfy cifrado con DPAPI vía Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotación y archivado de C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Analizador en tiempo real, estado y reparaciones
│   ├── windows-edition.ps1          # Detección de Home/Pro/Education/Enterprise
│   ├── apply-edition-hardening.ps1  # Hardening reversible según la edición
│   ├── ai_dns_guard.js              # Centinela AI de detección de amenazas y DGA
│   ├── decoy_dns.js                 # Generador de tráfico señuelo y ofuscación
│   ├── setup-unbound.ps1            # Instala el resolutor recursivo (hash verificado)
│   ├── apply-dns-profile.ps1        # Perfiles tor / speed / censorship / privacy
│   ├── rotate-upstream.ps1          # Rotación verificada de upstreams con DNSSEC y rollback
│   ├── tor-bridges.ps1              # Puentes obfs4/snowflake con --verify-config y ControlPort
│   ├── fortress-alerts.ps1          # Alertas externas opt-in por ntfy/Telegram (sin consultas)
│   ├── doh-tor-bridge.js            # Puente DNS-over-HTTPS sobre SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, servicios, watchdog, firewall, integridad
│   ├── watchdog-guard.ps1           # Resucita el watchdog y repara reglas/servicios
│   ├── integrity-check.ps1          # Manifiesto SHA256 y restauración
│   ├── harden-browser-privacy.ps1   # Fingerprint uniforme y cookies aisladas
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 desactivados
│   └── linux/nftables-fortress.sh   # Reglas anti-fuga nftables para Linux (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Lanzador silencioso en segundo plano para Watchdog
│   ├── start_ai_guard.vbs           # Lanzador silencioso para Centinela AI
│   └── start_decoy.vbs              # Lanzador silencioso para Tráfico Señuelo
├── docs/
│   ├── ARCHITECTURE.md              # Documentación técnica y modelo de amenazas
│   ├── EDICIONES-WINDOWS.md         # Matriz por edición y funcionamiento por Ethernet
│   └── WINDOWS_PORT_53_FIX.md       # Explicación a fondo del fix para SharedAccess
├── tools/                           # Scripts utilitarios para migración y hardening avanzado
│   ├── build_master_fortress.js     # Constructor de configuración unificada
│   ├── apply_full_frontier_hardening.js # Optimizador TLS local y amnesic logs
│   ├── apply_maximum_hardening.js   # Inyector de protección Bogus NXDOMAIN y TTL
│   ├── apply_server_security_privacy.js # Restricciones de red privada y rate limiting
│   └── update_adguard_settings.js   # Actualizador selectivo de reglas y bootstraps
├── COMPROBAR_SNORT.cmd              # Comprobación en 1 clic de Snort IDS + The Fortress
├── GESTOR_SNORT.cmd                 # Menú de gestión de Snort IDS (12 opciones)
├── snort-manager.ps1                # Programa de gestión de Snort IDS (estado, alertas, reglas, servicio...)
├── verify_snort.ps1                 # Suite de verificación integral de Snort IDS
├── revert_snort.ps1                 # Reversión limpia de Snort sin tocar AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Guía técnica completa de Snort 2.9.x en Windows 11
├── CHANGELOG.md                     # Registro detallado de versiones y correcciones
├── CONTRIBUTING.md                  # Guía de contribución y estándares del código
├── SECURITY.md                      # Política de seguridad y reporte de vulnerabilidades
├── .gitignore                       # Protección estricta de credenciales, logs y claves
├── LICENSE                          # Licencia MIT
└── package.json                     # Metadatos del proyecto
```

---

## 📚 Wiki Documentação oficial e completa

Toda a documentação técnica completa está disponível no **[Wiki GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki) Officer**:

* 📖 **[Manual Mestre Integral de Fortaleza (wiki-adcare)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard)**: Filosofia, modelo de ameaça, diagramas e configuração completa.
* 🏛️ **[Arquitetura e Fluxo de Dados](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos)**: Diagrama de sequência temporária, cache otimista RAM e ciclo de pacotes.
* 🔒 **[criptografia DNSSEC & Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica)**: Cadeia de confiança (KSK / ZSK / RSIG) e neutralização do sequestro por ISPs.
* 🛠️ **[Solução final da porta 53 no Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11)**: `ipnathlp.dll` engenharia inversa, uso `IcsDnsEnabled` e arbitragem de soquete.
* 🤖 **[Sentinel IA e Seat Traffic](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo)**: Algoritmo de Entropia de Shannon para DGA, faróis C2 e jitter aleatório (20-55s).
* 🎯 **[Listas de imóveis e federais](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia)**: Diretório de listas ativas, sintaxe avançada e feeds dinâmicos (URLhaus / ThreatFox).
* 🌐 **[Navegação e](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas)**: Cliente em destaque Olá (ECH), desativação do LLMNR, NetBIOS e WPAD no Windows.
* 🔎 **[Snort 2.9.x IDS Nativo do Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11)**: Integração passiva com Npcap e WinDivert, 55 regras locais, gerenciador de console, alertas `ntfy` usando Tor e reversão.
* 📡 **[Integração ao roteador e dispositivos móveis](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles)**: Proteção para toda a LAN (TVS inteligentes, móveis, consoles) e VPN móvel (WireGuard / Tailscale).
* ⚡ **[Benchmarks e testes de desempenho](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento)**: Empréstimo em 0 ms com cache otimista, impacto de memória (< 180 MB) e scripts de teste.
* 🚨 **[Operação e Recuperação de Desastres](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery)**: Procedimentos de manutenção, rotação de Tor e playbooks com incidente.
* 🏫 **[Redes Universitárias, VPN e](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red)** Cortes de Ligação: Um diagnóstico completo do campus (*eduroam*), portais cativos, VPN + DNS e outros cortes de rede.
* 🔍 **[Test Zero Trust (Zero Faith)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias)**: 8 testes independentes e destrutivos para provar que toda a proteção realmente atua.

---

## Projeto de Suporte 💚 (Revolution)

O projeto é e continuará a ser de código aberto sob licença do MIT. Se é contigo
útil, você pode dar diretamente à minha conta Revolut, sem lojas, licenças
e ordens por meio:

**https://revolut.me/jpscalero**

O botão **Patrocinador** do GitHub usa o link indicado em
[`.github/FUNDING.yml`](.github/FUNDING.yml). Sem passarela, sem carrinho,
ou informações do cliente: A doação é feita no Revolut e este repositório não é
Ele não recebe nada.

## 🧭 Canais oficiais (todos no GitHub)

| O quê? | Onde |
|---|---|
| Código e documentação | Este repositório e o [`docs/`](docs/) |
| Cargas | [Reações](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Apoio comunitário | [Emissões](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Subvenções | [Revolut](https://revolut.me/jpscalero) |

Nenhum site externo: Cobertura, documentação técnica e desenvolvimento
eles vivem nos lançamentos de Readme, `docs/` e GitHub.

## Autor do 👤
* **Jpscalero** - [GitHub](https://github.com/jpscalero)

## Licença e Políticas 📄
* **Licença:** Licença MIT. Veja o arquivo [LICENSE](LICENSE) para mais detalhes.
* **História das Alterações**: Verifica o [CHANGELOG.md](CHANGELOG.pt.md).
* **Security e** Reporting: Verifica o [SECURITY.md](SECURITY.pt.md).
* **Guia de Contribuição:** Verifica o [CONTRIBUTING.md](CONTRIBUTING.pt.md).

---

## Estado e fases do projecto 🧭

| Fase | Conteúdo | Estado |
|---|---|---|
| 1. Profissionalização | IC Reactual (PowerShell, Node, config, secrets, docs), números e modelos PR, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Correcções na produção | Falha de rede, `config/.env` ACL, SHA256 Node portátil, `.cmd` / `.vbs` lançador e sem loops | ✅ |
| 3. Privacidade e Endurecimento | `AI_MODE`, isolamento do circuito de Tor, Firewall 853 / mDNS, navegador DoH, Suite de 27 testes | ✅ |
| 4. Operação | Desinstalador com rollback, testes não-rede, `-DryRun` no instalador, perfil Docker / Linux + `nftables` | ✅ |
| 5. Independência e protecção | Unbound recursivo, perfis DNS, rotação verificada, pontes Tor, alertas de opt-in, camada anti-manuseamento e integridade SHA256 | ✅ |

## Privacidade do Sentinel 🔒: Modo AI  

O sentinela precisa ver domínios para detectar DGA e beatoning, e isso é ruim com
A promessa de privacidade. `AI_MODE` assume um compromisso explícito:

| Modo | O que se passa com o equipamento? | Detecção | Utilização recomendada |
|---|---|---|---|
| `off` | Nada. | Heurísticas locais | Máxima privacidade |
| `local` | Nada (modelo em `127.0.0.1:11434`) | Modelo local | com GpU / RAM suficiente |
| `aggregate` *(padrão)* | Haxixe com sal + entropia, comprimento e TLD | Média | Uso diário |
| `full` | Domínio completo para Gemini | Alta | Depuração |

## Verificação 🧪

```powershell
# Suite completa (requiere administrador)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Tests unitarios del centinela (sin red, sin admin, sin credenciales)
node --test tests/

# Invariantes de configuración (YAML + garantías de privacidad)
python tools/validate_fortress_config.py
```

> Verificação **2026-11-28:** foram corrigidos o batimento cardíaco / ACL do cão de guarda,
> acesso a variedade, NetBIOS excelente e fortalecimento de testes DNS.
> Resultado final: **23 / 23**. Relatório completo, causas raiz e limites DNS
> [docs/VERIFICACION-2026-11-28.md](docs/VERIFICACION-2026-11-28.pt.md).
>
> Com as regras anti-fuga de hoje, DNS não resolve e
> estado funcional é `127.0.0.1` e o Failsecure mantém-no. Não desativar
> Porta 53 fracassada ou aberta sem rever o modelo de ameaça.

## 🆘 Se algo falhar

1. **Sem Internet após uma mudança**: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Sem Resolução Geral**: Revisão `failsafe.log` modo de emergência deixar DNS público.
3. **Voltar para completamente**: `scripts\uninstall_fortress.ps1` (preserva dados exceto `-RemoveData`).
4. Um guia completo para [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.pt.md).

## Documentação 📚

| Documento | Conteúdo |
|---|---|
| [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.pt.md) | Instalação a partir de zero para iniciantes |
| [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.pt.md) | Home / Pro / Educação / Empresa, módulos e Ethernet |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.pt.md) | Desenho e fluxo de dados |
| [docs/LIMITS.md](docs/LIMITS.pt.md) | O que NÃO protege a fortaleza |
| [docs/THREAT-MODEL.md](docs/THREAT-MODEL.pt.md) | Modelo de ameaça |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.pt.md) | Desafios típicos e solução |
| [docs/ANALYZER.md](docs/ANALYZER.pt.md) | Analisador e reparos em tempo real |
| [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.pt.md) | Roteiro completo de arquitetura (`2.2.1 → 5.0.0`) com critérios de saída |
| [docs/LINUX.md](docs/LINUX.pt.md) | Perfil do Linux / Docker |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.pt.md) | Integração natural do Snort 2.9.x Win64 IDS, regras locais, Tor / `ntfy` alertas, verificação e reversão de 1 clique |
