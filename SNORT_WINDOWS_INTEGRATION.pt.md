# Integração Nativa do Snort 2.9.x IDS no Windows 11 ("The Fortress")

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Estado:** Integração verificada e operacional em modo IDS passivo no Windows 11 Pro sem interferir com o AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) ou GoodbyeDPI (`WinDivert64.sys`).

---

## 1. Versões e Componentes Implantados

| Componente | Versão / Compilação Verificada | Caminho / Serviço |
| :--- | :--- | :--- |
| **Sistema Operacional** | Microsoft Windows 11 Pro `10.0.26300` (64-bit) | Host Windows |
| **Snort IDS** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64-bit) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | Serviço `GoodbyeDPI` (`Running`, coexiste com `npcap`) |
| **AdGuard Home** | Escuta exclusivamente em `127.0.0.1:53` e `::1:53` (TCP/UDP) | Serviço `AdGuardHome` (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · Control `9051` · DNSPort `5350` | Serviço `tor` (`Running`) |

---

## 2. Mapa de Caminhos, Serviços e Tarefas Agendadas

### Arquivos do repositório

- **Instalador e integrador do Snort:** `scripts/setup-snort.ps1` (detecta automaticamente o adaptador LAN ativo, sub-rede, IP local, gateway e caminho NPF; suporta `-DryRun` e `-Undo`).
- **Modelo de configuração:** `config/snort.conf.template` (gera `C:\Snort\etc\snort.conf`).
- **Regras locais versionadas:** `config/local.rules` (27 regras ativas de linha única, SID `1000001`–`1000081`, utilizando as variáveis `$HOME_NET`, `$LOCAL_IP` e `$GATEWAY_IP`).
- **Monitor de notificações push seguro (`ntfy`):** `scripts/snort-notify.ps1` (implantado em `C:\Snort\snort-notify.ps1`).
- **Rotação de logs:** `scripts/snort-logrotate.ps1` (implantado em `C:\Snort\snort-logrotate.ps1`).
- **Watchdog do The Fortress:** `scripts/watchdog.ps1` (implantado em `C:\AdGuardHome\watchdog.ps1`).
- **Verificação em 1 clique:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Reversão completa:** `revert_snort.ps1`.

### Arquivos de produção (`C:\Snort` e `C:\AdGuardHome`)

- **Binário do Snort:** `C:\Snort\bin\snort.exe` (as DLLs WinPcap de 32 bits empacotadas pelo instalador do Snort foram movidas para `C:\Snort\bin\legacy-x86-winpcap-bak\` para que as DLLs Npcap x64 sejam carregadas em seu lugar).
- **Configuração:** `C:\Snort\etc\snort.conf` (backup original em `C:\Snort\etc\snort.conf.orig`).
- **Regras locais:** `C:\Snort\rules\local.rules`.
- **Pré-processadores:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` e `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Log de alertas (fonte da verdade):** `C:\Snort\log\alert.ids`.
- **Arquivos rotacionados:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **Configuração ntfy criptografada com DPAPI:** `C:\Snort\etc\notify.env` (ACL restrita a `SYSTEM`, `Administrators` e `LOCAL SERVICE` / `S-1-5-19` somente leitura).
- **Log do monitor de notificações:** `C:\Snort\log\notify\snort-notify.log`.
- **Backup pré-Snort e manifesto:** `C:\AdGuardHome\backup-pre-snort\` e `C:\AdGuardHome\fortress.manifest.json`.

### Serviços e Tarefas Agendadas

- **Serviço do Windows `SnortIDS`** (NSSM, `Automatic`, dependência `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **Tarefa `Snort_Notify_Watcher`**: executa `C:\Snort\snort-notify.ps1` na inicialização sob a conta de privilégio mínimo `S-1-5-19` (`LOCAL SERVICE`, reinicialização automática em caso de falha, leitura via `FileShare.ReadWrite | Delete`, deduplicação geral de `20 s` / descoberta de `60 s`, limite de rajada de 6 envios por `15 s` com agrupamento de eventos).
- **Tarefa `Snort_LogRotate`**: executa `C:\Snort\snort-logrotate.ps1` diariamente às `03:30` e a cada `6 h` (rotaciona e compacta `alert.ids` quando `> 10 MB` ou com `-Force`, mantém 14 arquivos `.zip`, remove capturas de pacotes `snort.log.*` `> 24 h`).
- **Tarefa `AdGuardHome_Fortress_Watchdog`**: monitora o serviço `SnortIDS`, o processo `snort.exe`, a existência/crescimento de `C:\Snort\log\alert.ids` e o processo `snort-notify.ps1` (`Snort_Notify_Watcher`).

---

## 3. Implantação em uma Nova Máquina

1. Instale o **Npcap** (com *Loopback Support* ativado, deixando o `WinDivert` intacto) e o **Snort 2.9.x Win64** em `C:\Snort` (você pode passar caminhos de instaladores locais via parâmetros caso ainda não estejam presentes).
2. Execute como Administrador:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Verifique tudo clicando duas vezes em **`COMPROBAR_SNORT.cmd`** (ou executando `verify_snort.ps1`).

---

## 4. Interfaces NPF e Limitações do Windows 11

Saída relevante de `snort -W` (requer `C:\Windows\System32\Npcap` e `C:\Snort\bin` no `PATH` da máquina):

| Função | Interface Típica | Caminho NPF | Finalidade |
| :---: | :--- | :--- | :--- |
| **Primária** | Adaptador físico ativo (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` | **Serviço `SnortIDS`**: sub-rede `<SUBRED_LAN>`, tráfego de saída, vazamentos DNS/DoT, descoberta na LAN |
| **Opcional** | `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` | **Sob demanda**: tráfego `127.0.0.1` (AdGuard `127.0.0.1:53`, Tor `9050`, testes locais contra `<IP_LOCAL>`) |

### Notas técnicas e limitações documentadas

1. **DLLs de 32 bits dentro do instalador oficial Snort 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` instala `snort.exe` e `lib\` em 64 bits, mas coloca as versões de 32 bits de `wpcap.dll`, `Packet.dll`, `WanPacket.dll` e `npptools.dll` dentro de `C:\Snort\bin\`. Movê-las para `legacy-x86-winpcap-bak\` e adicionar `C:\Windows\System32\Npcap` no início de `PATH` e `AppEnvironmentExtra` garante que o Snort carregue as DLLs Npcap (`1.89`) x64 autênticas sem tocar no `WinDivert`.
2. **Offload de checksum em placas de rede do Windows:** `snort.conf.template` define `config checksum_mode: none` para que pacotes de saída capturados pelo Npcap antes do offload de checksum em hardware não sejam descartados silenciosamente pelo Snort.
3. **Tráfego de loopback (`127.0.0.1`) e autoconexões para `<IP_LOCAL>`:** No Windows, conexões do próprio host para `127.0.0.1` ou para seu próprio IP passam por `\Device\NPF_Loopback` em vez da NIC física. O serviço persistente monitora o adaptador físico para evitar ruído constante de `decoy_dns.js` / `doh-tor-bridge.js` e contenção em `alert.ids`. Para inspecionar o loopback sob demanda:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. **Modo promíscuo em Wi-Fi (802.11 Managed Mode):** Com o Npcap em Wi-Fi (`Dot11Support=0`), o Snort captura passivamente tráfego real **multicast/broadcast/Camada 2** de terceiros na LAN (verificado por meio de quadros mDNS IPv4/IPv6 de terceiros para `224.0.0.251:5353` / `ff02::fb:5353`). No modo infraestrutura 802.11 sem Monitor Mode ou Ethernet cabeada, o firmware Wi-Fi descarta tráfego unicast endereçado exclusivamente a outros MACs da LAN.
5. **Interação com o Firewall do Windows (WFP) e AdGuard Home:**
   - As regras `AdGuard_Block_Outbound_DNS_UDP/TCP` bloqueiam DNS de saída na camada WFP antes de alcançar o driver LWF do Npcap; o Snort atua como uma segunda camada de detecção caso o firewall seja desativado ou contornado.
   - O AdGuard Home bloqueia domínios configurados retornando `0.0.0.0` no DNS (`127.0.0.1:53`); se um cliente tentar conexões HTTP/HTTPS diretas por IP com um cabeçalho `Host` ou SNI monitorado, o Snort ainda o detectará mesmo com o `GoodbyeDPI` ativo.

---

## 5. Resumo das Regras em `config/local.rules`

| SID | Protocolo / Fluxo | Descrição / Mensagem |
| :--- | :--- | :--- |
| `1000001`–`1000005` | TCP/UDP (`any`, `53`, `80,443,8080`) | Acesso a `facebook` (HTTP/SNI/DNS) e domínios monitorados (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) e pings externos |
| `1000020`–`1000028` | TCP -> `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, payload `Nmap`) e varreduras na LAN |
| `1000030` | TCP -> `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP -> `$HOME_NET 3389` | `"Intento de conexión RDP"` |
| `1000050`–`1000051` | UDP/TCP `$HOME_NET -> ![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000071` | UDP `[53,5353,5355,137]` / TCP `[53,80,8080]` | `"Posible ataque WPAD"` (`content:"wpad"; nocase;`) |
| `1000080`–`1000081` | TCP | Vazamentos de DoT (`853`) fora do Tor e sondagens externas contra portas internas do Fortress (`3000,5335,5336,5350,9050,9051`) |

---

## 6. Resultados da Validação

| # | Verificação Obrigatória | Resultado | Evidência Observada |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` e `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 interfaces NPF listadas (adaptador físico + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `27 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | Regra ICMP (`ping` para o gateway) | **PASS** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` registrado em `C:\Snort\log\alert.ids` |
| 3b | Regras Nmap (SYN, FIN, XMAS, NULL, Payload) e SSH `:22` | **PASS** | `SID 1000020`, `1000030` disparados via socket TCP em `\Device\NPF_Loopback`; `SID 1000020`–`1000027`, `1000030`, `1000081` disparados no adaptador físico (`alert.ids`) via quadros L2 de `wpcap.dll` |
| 3c | Regra RDP (`:3389`) | **PASS** | `SID 1000040`: `"Intento de conexión RDP"` disparado via socket TCP no adaptador físico e Loopback |
| 3d | Domínios monitorados (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` disparados via HTTP TCP `:80` e `SID 1000002` (DNS UDP `:53`) no Loopback |
| 3e | Vazamentos de DNS (`:53`) e DoT (`:853`) | **PASS** | Firewall WFP bloqueia socket UDP `:53` de saída antes de alcançar o adaptador físico; `SID 1000050`, `1000051` e `1000080` verificados em `alert.ids` via `wpcap.dll` |
| 3f | Descoberta local e WPAD | **PASS** | `SID 1000060` (mDNS passivo na LAN), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` e `SID 1000071` (WPAD UDP/TCP) registrados em `alert.ids` |
| 4 | Modo promíscuo / tráfego de terceiros na LAN | **PASS (limite 802.11)** | Quadros multicast mDNS IPv4/IPv6 de terceiros capturados passivamente; unicast 802.11 de terceiros limitado pelo firmware Wi-Fi sem Monitor Mode |
| 5 | `C:\Snort\log\alert.ids` e rotação | **PASS** | `alert.ids` ativo e crescendo durante os testes; `snort-logrotate.ps1` (`ExitCode: 0`) e arquivo zip `C:\Snort\log\archive\alert-*.ids.zip` verificados |
| 6 | Serviço persistente do Windows e Watchdog | **PASS** | `SnortIDS` (`Automatic`, `Running`); após `Stop-Service SnortIDS -Force`, `watchdog.ps1` o recuperou em **4 s** e registrou `SNORT_RESTART`; `integrity-check.ps1 -Verify` OK (`49` arquivos) |
| 7 | Notificações push seguras (`ntfy`) | **PASS** | Teste manual (`snort-notify.ps1 -Test`) e alertas reais entregues via `tor-socks5` (com fallback HTTPS direto); limite de rajada em 6 envios/`15 s` e `20 s`/`60 s` por SID; IPs internos sanitizados (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Coexistência com o The Fortress e latência | **PASS** | `test_fortress.ps1` **28/28 OK** e `verify_snort.ps1` **28/28 OK**; `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` em estado `Running`; DNS local `40 ms` (sem cache) / `1 ms` (em cache); saída Tor `223 ms` |

---

## 7. Gerenciamento do Canal Seguro ntfy e Rotação de Tópico

O tópico aleatório de alta entropia (`fortress-snort-<32 hex>`) é criptografado usando **DPAPI (`LocalMachine`)** dentro de `C:\Snort\etc\notify.env` e nunca é gravado em logs ou no código-fonte.

- **Visualizar a URL de assinatura atual** (somente Administrador, para assinar no aplicativo móvel `ntfy`):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Rotacionar o tópico criptograficamente** (gera um novo tópico de 128 bits, criptografa novamente `notify.env` e reinicia o monitor):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Enviar um push de teste manual:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Reversão Completa

Para remover de forma limpa a integração do Snort (serviços, tarefas agendadas, processo do monitor, entradas adicionadas ao `PATH`, pasta `C:\Snort` e restaurar `watchdog.ps1` + `fortress.manifest.json` originais) sem tocar em `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` ou `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

---

## Atualização v2.2.9

Esta tradução é baseada na versão 2.2.3 guardada no backup local. As novidades 2.2.4–2.2.9 (instalador verificado por SHA-256/Authenticode, notificações Snort fail-closed via Tor, failsafe DNS tolerante, 55 regras Snort e 12 idiomas) estão em [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
