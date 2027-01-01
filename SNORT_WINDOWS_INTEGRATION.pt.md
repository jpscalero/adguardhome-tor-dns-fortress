# Integração nativa de Snort 2.9.x ids no Windows 11 ("A Fortaleza")

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Estado:** Integração controlada e operativa no modo IDS passivo no Windows 11 Pro sem interferir com AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) e GoodbyeDPI (`WinDivert64.sys`).

> Repositório **e Reedição dedicado ao Snort:** [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress) (pacote de libertação `v1.0.0`, `snort-fortress-v1.0.0.zip`). Seu instalador `INSTALAR_SNORT.cmd` funciona de duas maneiras que são automaticamente detectáveis:
>
> - **Autónoma (apenas Snort):** não requer AdGuard Home, Tor e GoodbyeDPI. Monitoramento de notificações ntfy por HTTPS e 23 check (`verify_snort.ps1 -Standalone`).
> - Junta **(com a Fortaleza):** ntfy by Tor com backup HTTPS direto, backup de datchdog / variedade `C:\AdGuardHome\backup-pre-snort` e verificação de 28.
>
> Este documento descreve a integração em The Fortress O repositório Snort Fortress contém o guia completo de ambas as maneiras.

---

## 1. Visitas e Componentes Desdobrados

| Componente | Versão / Verificação de Compilação | Rota / Serviço |
| :--- | :--- | :--- |
| Sistema operativo  | Microsoft Windows 11 Pro `10.0.26300` (64 bits) | Janelas da máquina |
| **Snort ids** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64 bits) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | Serviço `GoodbyeDPI` (`Running`, coexiste com `npcap`) |
| **AdGuard Home** | Ouça exclusivamente `127.0.0.1:53` e `::1:53` (TCP / UDP) | Serviço `AdGuardHome` (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · Controle `9051` · DNSPort `5350` | Serviço `tor` (`Running`) |

---

## 2. Roteiro, Serviços e Tarefas Agendadas

### Ficheiros no repositório

- **Snort instalador e integrador:** `scripts/setup-snort.ps1` (autodetectar adaptador ativo LAN, subrede, IP local, gateway NPF e caminho) suporta `-DryRun` e `-Undo`).
- **Modelo de Configuração:** `config/snort.conf.template` (gera `C:\Snort\etc\snort.conf`).
- **Regras locais versionadas:** `config/local.rules` e `extras/snort/local.rules` (mesmo conjunto de **76 regras** em ASCII, SID `1000001`–`1000133`, com variáveis `$HOME_NET`, `$LOCAL_IP` e `$GATEWAY_IP`; inclui `1000072` para `/wpad.dat`, `1000113` para DoQ e as 20 regras `v3.0.0` `1000114`–`1000133` contra DoH bypass, DNS tunneling, vazamento `.onion`, C2 moderno, movimentação lateral e LOLBins).
- **Watcher push secure (`ntfy`):** `scripts/snort-notify.ps1` (empregado em `C:\Snort\snort-notify.ps1`).
- **Rotação de Log:** `scripts/snort-logrotate.ps1` (empregado em `C:\Snort\snort-logrotate.ps1`).
- **cão de guarda da Fortaleza:** `scripts/watchdog.ps1` (empregado em `C:\AdGuardHome\watchdog.ps1`).
- Verificação **1- clique:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Snort Manager:** `GESTOR_SNORT.cmd` + `snort-manager.ps1` (12 opções: estado, alertas, regras, configuração, verificação, serviço, rotação, notificações, integridade, relatório, tarefas e ajuda).
- **Reversão completa:** `revert_snort.ps1`.

### Ficheiros em produção (`C:\Snort` e `C:\AdGuardHome`)

- **Snort binário:** `C:\Snort\bin\snort.exe` (O DLS do Winpchap x86 incluído no pacote Snort foi movido para `C:\Snort\bin\legacy-x86-winpcap-bak\` para carregar o DLS do Npcap x64).
- **Configuração:** `C:\Snort\etc\snort.conf` (repouso original em `C:\Snort\etc\snort.conf.orig`).
- **Regras locais:** `C:\Snort\rules\local.rules`.
- **Pré- processadores:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` e `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Log of alertas (fonte da verdade):** `C:\Snort\log\alert.ids`.
- **Ficheiro de rotação comprimido:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **Criptografia DPAPI de ntfy:** `C:\Snort\etc\notify.env` (ACL restrito a `SYSTEM`, `Administradores` e `SERVICIO LOCAL` / `S-1-5-19`).
- **Log do observador:** `C:\Snort\log\notify\snort-notify.log`.
- **Aposentadoria e variedade:** `C:\AdGuardHome\backup-pre-snort\` e `C:\AdGuardHome\fortress.manifest.json`.

### Serviços agendados e tarefas

- **Windows Service `SnortIDS`** (NSSM, `Automatic`, `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **Task `Snort_Notify_Watcher`**: executar `C:\Snort\snort-notify.ps1` na inicialização com privilégios mínimos `S-1-5-19` (`LOCAL SERVICE` / `SERVICIO LOCAL`, reinicialização automática com mau funcionamento, leitura com `FileShare.ReadWrite | Delete`, duplicação `20 s` General `60 s` 6 remessas em `15 s` com agrupamento de eventos).
- Teste **`Snort_LogRotate`**: Correr `C:\Snort\snort-logrotate.ps1` diariamente para `03:30` e cada `6 h` (quebrado e comprimir `alert.ids` como ultrapassa `10 MB` ou com `-Force`, preserva 14 arquivos `.zip` e purga `snort.log.*` > `24 h` capturas).
- Teste **`AdGuardHome_Fortress_Watchdog`**: monitoramento `SnortIDS`, processo `snort.exe`, existência / crescimento `C:\Snort\log\alert.ids` e processo `snort-notify.ps1` (`Snort_Notify_Watcher`).

---

## 3. Implantação em uma nova equipe

1. Instale **Npcap** (com *Loopback Support* ativado sem `WinDivert`) e **Snort 2.9.x Win64** no `C:\Snort` (você pode passar os instaladores locais por parâmetro se eles estiverem ausentes).
2. Ele corre como Administrador:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Verifique todos com duplo clique **`COMPROBAR_SNORT.cmd`** (ou execute `verify_snort.ps1`).

---

## 4. Interfaces NPF e restrições no Windows 11

Lista importante de `snort -W` (requer `C:\Windows\System32\Npcap` e `C:\Snort\bin` no sistema `PATH`):

| Papel | Interface típica | Rota NPF | Utilização |
| :---: | :--- | :--- | :--- |
| **Principal**| Adaptador físico ativo (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` |**Service `SnortIDS`**: Subrede `<SUBRED_LAN>`, tráfego terceirizado, vazamentos de DNS / DoT, descoberta de LAN |
| **Opcional**| `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` |**Sob demanda**: Tráfego `127.0.0.1` (AdGuard `127.0.0.1:53`, Tor `9050`, testes locais contra `<IP_LOCAL>`) |

### Notas técnicas e restrições documentadas

1. **32-bit DLLs no instalador oficial Snort 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` instala `snort.exe` e `lib\` 64 bits, mas inclui `wpcap.dll`, `Packet.dll`, `WanPacket.dll` e `npptools.dll` a 32 bits dentro `C:\Snort\bin\`. Para colocá-los de volta em `legacy-x86-winpcap-bak\` e colocar antes `C:\Windows\System32\Npcap` em `PATH` e `AppEnvironmentExtra`, Snort carrega os verdadeiros dls x64 de Npcap (`1.89`) inalterado `WinDivert`.
2. **Checksum descarregamento em janelas NIC:** Em `snort.conf.template` figura `config checksum_mode: none` para que os pacotes de saída capturados pelo Npcap antes de baixar o checksum por hardware não sejam excluídos pelo Snort.
3. **Loopback Traffic (`127.0.0.1`) e ligações automáticas com `<IP_LOCAL>`:** No Windows, conexões de seu próprio host para `127.0.0.1` ou seu próprio IP circulam através do `\Device\NPF_Loopback` e não passam através do NIC físico. O adaptador físico é priorizado em serviço contínuo para evitar ruído constante de `decoy_dns.js` / `doh-tor-bridge.js` e evitar contenção de `alert.ids`. Para inspecionar o loopback imediatamente:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. Modo Promiscuo no WiFi (802.11 Modo gerenciado):com Npcap sobre Wi-Fi (`Dot11Support=0`), Snort captura tráfego real de terceiros emmulticast / Roadcast / cape 2da LAN (verificado com modelos) mDNS IPv4 / IPv6 de outros equipamentos de rede local para `224.0.0.251:5353` / `ff02::fb:5353`). No Wi-Fi em modo de infraestrutura sem monitor de modo ou cabo Ethernet, o firmware 802.11 descarta unicast destinado exclusivamente a outras LAN MACs.
5. **Interação com o Windows Firewall (WFP) e AdGuard Home:**
   - As regras `AdGuard_Block_Outbound_DNS_UDP/TCP` bloqueiam as consultas de DNS do PAM antes de chegar ao driver Npcap LWF. Snort atua como um segundo detector se o firewall foi desativado ou iludido.
   - Os blocos AdGuard Home estabeleceram domínios devolvendo `0.0.0.0` ao DNS (`127.0.0.1:53`); Se um cliente tenta IP diretamente HTTP / HTTPS com monitoramento `Host` ou SNI, Snort detecta-o mesmo com `GoodbyeDPI` ativo.


6. **Multicast local em `HOME_NET` (2.2.7):** `HOME_NET` inclui `224.0.0.0/4`, bem como a LAN e `127.0.0.1/32`. Assim, o SSDP / UPnP e mDNS da LAN não coincidem com `!$HOME_NET` e param de marcar alertas "para a Internet" (regra `1000100`). O tráfego multicast suspeito continua abrangido por regras específicas.

---

## 5. Resumo das Regras em `config/local.rules` (76 regras)

| SID | Protocolo / Fluxo | Descrição / mensagem |
| :--- | :--- | :--- |
| `1000001`–`1000009` | TCP `[80,8080]` (`http_header`), UDP `53` e TLS SNI `443` (`1000006` - `1000009`) | Acesso aos domínios `facebook` (HTTP / SNI / DNS) e de monitorização (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) e ping externo |
| `1000020`–`1000028` | TCP - > `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, Payload `Nmap`) e LAN varrendo |
| `1000030` | TCP - > `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP - > `$LOCAL_IP 3389` | `"Intento de conexión RDP"` (apenas para a máquina protegida) |
| `1000050`–`1000051` | UDP / TCP `$HOME_NET ->![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000072` | UDP `[53,5353,5355,137]` / TCP `[80,8080]` | `"Posible ataque WPAD"`: `1000070` `content:"wpad"` (UDP), `1000071` `content:"wpad"; http_header` (TCP) e `1000072` `content:"/wpad.dat"; http_uri` (TCP) |
| `1000080`–`1000081` | TCP | Fuga DoT (`853`) fora de Tor e uma tentativa externa em portos internos Fortaleza (`3000,5335,5336,5350,9050,9051`) |
| `1000090`–`1000094` | TCP / ICMP - > `$LOCAL_IP` | Força Gist SSH (`22`) e RDP (`3389`) com 6 SYN / 60 s, varredura comum de portas (8 / 5 s), varredura SYN (25 / 10 s) e inundação ICMP (20 / 5 s) com `detection_filter` |
| `1000095`–`1000099`, `1000104` | TCP `!$HOME_NET -> $LOCAL_IP` e `$HOME_NET ->!$HOME_NET` | Acesso remoto de fora da LAN (`21,22,23,445,3389`) e Telnet (`23`), FTP (`21`), SMB (`445`), RDP (`3389`) e VNC (`5900`) à Internet |
| `1000100`–`1000103` | UDP `1900`, TCP backdoor, ICMP | SSDP / UPnP para a Internet (exclui multicast local), conexões para portas backdoor / C2 (`1337,4444,4445,6667,31337`), entrada de Internet para essas portas e exfiltração ICMP (`dsize:>100`) |
| `1000105`–`1000112` | TCP `[80,8080]` (`http_header` / `http_uri`) | Agentes do utilizador `curl`, `wget`, PowerShell, `python-requests` e `Go-http-client` `.exe`, `.ps1` e `.bat` downloads por HTTP |
| `1000113` | UDP `$HOME_NET -> !$HOME_NET 853` | Possível vazamento DNS-over-QUIC (`853/UDP`) fora do Tor |
| `1000114`–`1000117` | TCP/UDP `443` para IPs DoH e SNI TLS | Vazamento DoH direto TCP/UDP `443` (Cloudflare/Google/Quad9/OpenDNS) e por SNI (`dns.google`, `cloudflare-dns.com`, NextDNS, AdGuard, OpenDNS) |
| `1000118`–`1000120` | UDP/TCP `53` | Consulta DNS UDP superdimensionada (`dsize:>200`, tunneling), rajada DNS TCP externa (10/30 s) e possível vazamento `.onion` fora do Tor |
| `1000121`–`1000123` | TCP C2 / IRC | Conexões de saída/entrada para portas habituais de C2 (`50050,50051,4443,8444,9999` — Cobalt Strike/Sliver) e canal IRC C2 (`NICK`/`JOIN`/`PRIVMSG`) |
| `1000124`–`1000127` | TCP LAN/Externo | Movimentação lateral WinRM (`5985/5986`), WMI/RPC (`135`), varredura/força bruta SMB (`445`, 6/30 s) e acesso externo a Kerberos/LDAP (`88,389,636`) |
| `1000128`–`1000133` | TCP `[80,8080]` / UDP `123` | LOLBins HTTP (`CertUtil`, `Microsoft BITS`, stagers `.hta`/`.vbs`/`.vbe`/`.jse`/`.wsf`), downloads `.dll`/`.msi` por HTTP e rajada NTP (`15/60 s`) |

---

## 6. Resultados da validação

| # | Teste obrigatório | Resultado | Provas |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` e `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 interfaces NPF listadas (adaptador físico + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `76 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | Regra ICMP (`ping` à porta) | **PASS** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` registado na `C:\Snort\log\alert.ids` |
| 3b | Regras Nmap (SYN, FIN, XMAS, NULL, Payload) e SSH `:22` | **PASS** | `SID 1000020`, `1000030` disparado por tomada TCP em `\Device\NPF_Loopback` `SID 1000020` - `1000027`, `1000030`, `1000081` disparado no adaptador físico (`alert.ids`) usando L2 com `wpcap.dll` |
| 3c | Regra RDP (`:3389`) | **PASS** | `SID 1000040`: `"Intento de conexión RDP"` disparado pelo soquete TCP para `$LOCAL_IP:3389` capturado no `\Device\NPF_Loopback` (ligações ao próprio hospedeiro não cruzam NIC físico) |
| 3d | Domínios de monitorização (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` disparados utilizando HTTP TCP `:80` e `SID 1000002` (DNS UDP `:53`) em Loopback |
| 3e | Fuga DNS (`:53`) e DoT (`:853`) | **PASS** | O Firewall WFP bloqueia o soquete UDP `:53` antes de atingir o adaptador físico. `SID 1000050`, `1000051` e `1000080` verificados em `alert.ids` utilizando `wpcap.dll` |
| 3f | Descoberta local e WPAD | **PASS** | `SID 1000060` (responsabilidade mDNS), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` (WPAD UDP), `SID 1000071` (WPAD `Host: wpad` em `http_header`) e `SID 1000072` (WPAD `/wpad.dat` em `http_uri`) registados na `alert.ids` |
| 4 | Modo / tráfego promíscuo que não seja LAN | **PASS (limite 802.11)** | Poços multicast mDNS IPv4 / IPv6 de terceiros passivamente capturados Unicast 802.11 entre terceiros limitados por firmware autoFi sem modo de monitor |
| 5 | `C:\Snort\log\alert.ids` e rotação | **PASS** | `alert.ids` ativado e crescendo durante o teste `snort-logrotate.ps1` (`ExitCode: 0`) e verificado arquivo comprimido `C:\Snort\log\archive\alert-*.ids.zip` |
| 6 | Serviço Windows persistente e cão de guarda | **PASS**| `SnortIDS` (`Automatic`, `Running`) após `Stop-Service SnortIDS -Force`, `watchdog.ps1` recuperou-o no**4 s** e registou `SNORT_RESTART`. `integrity-check.ps1 -Verify` OK (arquivos `49`) |
| 7 | Notificações de push seguras (`ntfy`) | **PASS** | Teste manual (`snort-notify.ps1 -Test`) e alertas reais entregues usando `tor-socks5` (com backup direto HTTPS) Fazendas limitadas a 6 remessas / `15 s` e `20 s` / `60 s` por SID; Imagem interna atualizada (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Coexistência com A Fortaleza e latência | **PASS**| `test_fortress.ps1`**28 / 28 OK**e `verify_snort.ps1`**28 / 28 OK** `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running` DNS local `40 ms` (sem cache) / `1 ms` Tor. `223 ms` saída |

> **Nota de repetição:** `C:\Snort\etc\threshold.conf` (`extras/snort/threshold.append`) limita cada SID por origem de 60 a 300 g. Se o `verify_snort.ps1` for executado novamente dentro dessa janela, alguns SID não são registrados e a verificação mostra AVSO. Espere 5 minutos ou reset `SnortIDS` para uma passagem clara.

---

## 7. ntfy Gestão segura de canais e rotação de tópicos

O tópico randomizado de alta entropia (`fortress-snort-<32 hex>`) é criptografado com **DPAPI (`LocalMachine`)** no `C:\Snort\etc\notify.env` e nunca é escrito em login ou código fonte.

- **Verifique a URL atual da assinatura** (apenas Administrador, para adicionar o canal ao aplicativo móvel `ntfy`):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Rodar o tópico criptograficamente** (gera uma nova representação de 128 bits `notify.env` e reinicia o observador):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Enviar teste manual:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Snort Manager (`GESTOR_SNORT.cmd` / `snort-manager.ps1`)

programa de console com menu para operar Snort sem recordar comandos. O lançador `GESTOR_SNORT.cmd` ordena elevação (UAC) e abre `snort-manager.ps1`. Ele também suporta o modo de automação direta:

```powershell
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 1
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 2 -Lineas 30
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 3 -Sid 1000090
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 10
```

| Opção | Função | Detalhe |
| :---: | :--- | :--- |
| 1 | Geral | Serviços, processo `snort.exe` (pID, uptime, CPU, memória), `alert.ids`, alertas 24 horas, tarefas, cão de observação, notificações, rotação e configuração |
| 2 | alertas | Alertas SID (top 15) e N finais com hora, SID, protocolo e origem → filtro de destino `-Sid` e `-Lineas` |
| 3 | Regras e filtros | As 76 regras (SID, revisão, protocolo, mensagem), os `event_filter` em `threshold.conf` e a busca de uma regra por SID |
| 4 | Configurar | Variáveis de rede, `checksum_mode`, `logdir`, `detection`, inclui, 17 pré-processadores, serviços e arquivos chave |
| 5 | Verificação | Executar `verify_snort.ps1` (completo, sem ntfy, sem Loopback ou com `-TestRecovery`) |
| 6 | Serviço | Ver estado, início, paragem ou reinicialização do `SnortIDS` |
| 7 | Rotação | `alert.ids` situação, `log\archive` arquivos e `snort.log.*` operações de captura `snort-logrotate.ps1 -Force` |
| 8 | Notificação | Estado do observador, últimas linhas de registro, teste push, veja tópico ou rotacione tópico |
| 9 | Integridade | `integrity-check.ps1 -Verify` e/ ou `test_fortress.ps1` |
| 10 | Relatório | Gera `C:\Snort\log\informe-snort-<fecha>.txt` com status, alertas, regras, filtros, configuração, tarefas e notificações |
| 11 | Tarefas | `Snort_*` e `AdGuardHome_Fortress_*` com status, desempenho final, resultado e desempenho seguinte |
| 12 | Ajuda | Guia detalhado para opções, arquivos, regras, filtros e resolução de problemas |

> O gerente só lê status e alertas nas opções de informação. Opções 5-10 executar ações reais (verifique, serviço, rotação, empurrar ntfy, integridade e relatório). Se você repetir a verificação em 5 minutos, `event_filter` pode dar AVIDOS.

---

## 9. Reversão completa

Para desinstalar a integração do Snort de forma limpa (serviços, tarefas, processo de observação, entradas `PATH` adicionadas, pasta `C:\Snort` e restaurar `watchdog.ps1` + `fortress.manifest.json`) sem tocar `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` e `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

## Actualização v2.2.9

- `scripts/snort-notify.ps1` é fechado com `SNORT_NTFY_VIA_TOR=1` (sem retrocesso direto, mas `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`) com retardo por Tor, SOCKS rotativo e retrocesso de 60 s.
- `scripts/snort-logrotate.ps1` purga login NSSM (conserva 10) e quebrado `snort-notify.log` `scripts/snort-health.ps1` e `scripts/watchdog.ps1` compartilhar o `Global\FortressSnortService` mutex.
- `1000103` (`dsize:>512`) e `1000110` - `1000112` (`pcre` anexo às normas de extensão efetiva) validadas com `snort -T`; `extras/snort/*.ps1` são `scripts/` wrappers `verify_snort.ps1` e `snort-manager.ps1` match `jpscalero/snort-fortress` v1.1.1.0.

## Actualização v2.2.10

- **`snort-notify.ps1`**: ACL do arquivo temporário `.curlcfg` com ASIs válidos (`S-1-5-18`, `S-1-5-32-544` e `S-1-5-19`) Ele é criado vazio e purificado com `icacls` verificado por `$LASTEXITCODE` e só então são URL / token escrito. O arquivo é excluído do `finally`.
- **`VER_SNORT.exe`**: O visor WINforms da `jpscalero/snort-fortress` v1.1.0 (sem Authenticode e com `FileVersion 0.0.0.0`) não é implantado conjuntamente na `C:\Snort`. Aposentadoria e retenção com encosto externo. Use `COMPROBAR_SNORT.cmd` ou `GESTOR_SNORT.cmd` Se você deseja obter o Visor, obtê-lo a partir do lançamento `snort-fortress`.
- **Alertas legítimos**: `1000060` (mDNS Irev4 / Irev6 de vizinhos como `.93`, `.108`, `.115` ou `fe80::...` local), `1000061` / `1000062` / `1000070` durante `verify_snort.ps1` (sondas de teste de `.247`) e `1000105` (Agente do Usuário) `curl` em testes) são detecções esperadas e não-funções do IRS. A máquina não emite LLMNR / NBT-NS / mDNS: `EnableMulticast=0`, `AutoDetect=0`, `NetbiosOptions=2` no activo e `Dnscache\Parameters\EnableMDNS=0`.
-  **Paridade**: `.gitattributes` Fixo `*.ps1`, `*.cmd` e `*.rules` em CRLF, `snort-notify.ps1`, `snort-health.ps1`, `snort-logrotate.ps1`, `snort-manager.ps1`, `verify_snort.ps1`, `revert_snort.ps1`, `COMPROBAR_SNORT.cmd`, `GESTOR_SNORT.cmd` e `rules\local.rules` ter SHA-256 idêntico ao repositório.

## Atualização v3.0.0 — 76 Regras, Correlação XDR e Roadmap Snort 3 / Suricata

- **+20 novas regras (`SID 1000114`–`1000133`) validadas com `snort -T`:** detecção passiva de bypass DoH TCP/UDP `443` e SNI, DNS tunneling UDP/TCP, vazamento `.onion`, portas C2 modernas (Cobalt Strike/Sliver/IRC), movimentação lateral WinRM/WMI/SMB/Kerberos, LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) e rajadas NTP, com `event_filter` dedicados em `extras/snort/threshold.append`.
- **Integração com Fortress XDR v4.5.2:** `fortress-xdr/src/xdr_snort.py` ingere `C:\Snort\log\alert.ids` em tempo real e correlaciona alertas NIDS com eventos Sysmon, JA4 e DNS no grafo de Kill Chains.
- **Purga de ACEs residuais na ACL por escopos:** `Set-FortressPathAcl` em `scripts/fortress-health.ps1` remove também qualquer SID explícito residual (`S-1-5-21-...`) antes de executar `Assert-FortressSnortAcl`.
- **Evolução documentada (Issues `#20`–`#24`):** bateria PCAP offline em CI, pipeline bidirecional Snort ↔ XDR ↔ AdGuard, atualizador comunitário via Tor, coexistência **Snort 3 Win64 Npcap** e **Suricata 7/8 (Linux/Gateway) com JA4 nativo + EVE JSON**.
