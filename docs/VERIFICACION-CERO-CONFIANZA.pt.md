# Verificação Zero-Trust: Provando que Tudo é Real

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

Para ter 100% de certeza de que **A Fortaleza** impõe proteção sobre o tráfego real da rede, em vez de exibir marcas verdes ou servir respostas antigas em cache, combine as suítes do repositório com estes **8 testes independentes, empíricos e destrutivos** a partir de uma janela do **PowerShell com elevação (Administrador)**.

---

## 0. Linha de base automatizada + teste de recuperação de falha ao vivo

Primeiro execute ambas as suítes de verificação integradas, passando `-TestRecovery` para `verify_snort.ps1` para que `SnortIDS` seja interrompido deliberadamente e cronometrado até que o Watchdog o reative:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

Em seguida, execute as **8 verificações independentes** abaixo para comprovar a aplicação física sem confiar apenas nas asserções internas.

---

## 1. Prova negativa de firewall: tentar um vazamento de DNS (deve falhar)

Se as regras da Plataforma de Filtragem do Windows (WFP) estiverem realmente ativas, qualquer tentativa direta de saída DNS, DoT ou DoH público **deve falhar**:

```powershell
# 1) Direct UDP DNS bypassing AdGuard -> MUST time out / fail
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) Direct outbound DNS-over-TLS (TCP 853) -> TcpTestSucceeded MUST be False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) Direct DoH request to a known public resolver IP (443) -> MUST fail / time out
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* **O que isso prova:** confirma que `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` e `AdGuard_Block_Outbound_DOH_IPs_TCP` estão sendo aplicadas ativamente no kernel. Se `8.8.8.8` retornar um registro A, há um caminho de vazamento aberto.

---

## 2. Propriedade exclusiva da porta 53 e zero conexões externas diretas do AdGuardHome

```powershell
# Verify only AdGuardHome listens on UDP port 53 (127.0.0.1 / ::1 only)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Check established TCP connections owned by AdGuardHome (NO external IPs on 53/443/853 allowed)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* **O que isso prova:** descarta o sequestro de IPv4 `:53` pelo `SharedAccess` (`svchost.exe`) e prova que `AdGuardHome.exe` envia consultas estritamente pelo loopback (`127.0.0.1:5336` ou `5350`), nunca diretamente para IPs de terceiros.

---

## 3. Prova cega de saída Tor, resolução `.onion` ao vivo e oráculo externo de vazamento de DNS

```powershell
# Compare your direct ISP IP against your Tor SOCKS5 exit IP (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Native .onion resolution via AdGuard -> Tor DNSPort 5350 (synthetic 10.192.0.0/10 mapping)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Abra também **`https://dnsleaktest.com`** (*Extended test*) ou **`https://ipleak.net`** no seu navegador:
* **O que isso prova:** `check.torproject.org` deve retornar `"IsTor":true` com um IP de saída diferente do IP do seu ISP; a consulta `.onion` deve retornar um IP sintético `10.192.x.x` (`AutomapHostsOnResolve`); e sites externos de verificação de vazamento nunca devem exibir o resolvedor DNS do seu ISP nem o seu IP residencial.

---

## 4. Contorno de cache, falha de validação DNSSEC ao vivo e bloqueio ativo de regras

Como o cache otimista em RAM responde a domínios repetidos em `0 ms`, teste com consultas que não podem ser forjadas a partir do cache:

```powershell
# 1) Intentionally broken DNSSEC signature -> MUST fail (SERVFAIL, no IP returned)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Firefox DoH canary blocked by AdGuard rules -> MUST return NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Unseen random subdomain (impossible to be pre-cached)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Abra `http://127.0.0.1:3000` -> **Registro de consultas** (*Query log*): verifique se o subdomínio aleatório acabou de resolver através de `127.0.0.1:5336` e se `use-application-dns.net` foi bloqueado. Se `dnssec-failed.org` retornar um endereço IP, a validação DNSSEC não está sendo aplicada.

---

## 5. Verificar que os navegadores não podem contornar o DNS do Windows via DoH integrado

* No **Chrome / Edge / Brave**: abra `chrome://policy`, `edge://policy` ou `brave://policy` e confirme que `DnsOverHttpsMode` exibe **`off`**.
* No **Firefox**: abra `about:config` e verifique se `network.trr.mode` está definido como `0` ou `5`.

---

## 6. Processos em segundo plano ativos, drivers de kernel paralelos (`Npcap` + `WinDivert`) e logs ativos

```powershell
# Active Node daemons (AI Sentinel, Decoy DNS and DoH/Tor Bridge)
Get-CimInstance Win32_Process -Filter "Name='node.exe'" |
  Select-Object ProcessId, CommandLine

# Kernel drivers coexisting without conflict
Get-CimInstance Win32_SystemDriver |
  Where-Object { $_.Name -in @('npcap', 'WinDivert') } |
  Select-Object Name, State, Status

# Fresh timestamps proving real ongoing execution
Get-Content C:\AdGuardHome\logs\decoy.log -Tail 5
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 5
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

* **O que isso prova:** tanto `npcap` quanto `WinDivert` devem exibir `Running`; `decoy.log` deve registrar atividade recente a cada `20–55 s` e `watchdog.heartbeat` deve permanecer com idade `< 120 s`.

---

## 7. Captura de pacotes Snort IDS ao vivo, crescimento em bytes de `alert.ids` e teste de push DPAPI/Tor

Não confie apenas no fato de `SnortIDS` exibir `Running`: gere tráfego real novo na rede e confirme o crescimento exato em bytes além da entrega criptografada por push:

```powershell
$log = 'C:\Snort\log\alert.ids'
$before = if (Test-Path $log) { (Get-Item $log).Length } else { 0 }

# Real ICMP ping to default gateway (triggers SID 1000010 on the physical adapter)
$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
ping.exe -n 2 $gw | Out-Null
Start-Sleep -Seconds 2

$after = (Get-Item $log).Length
Write-Host "alert.ids: $before -> $after bytes"
Get-Content $log -Tail 5

# Confirm DPAPI ciphertext inside notify.env (no plaintext secret) and trigger live ntfy push
Get-Content C:\Snort\etc\notify.env
powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
```

* **O que isso prova:** `alert.ids` cresce imediatamente no disco com carimbos de data/hora atuais, `notify.env` armazena texto cifrado prefixado com `DPAPI:` (`LocalMachine`) e seu telefone recebe o alerta de teste enviado pelo Tor SOCKS5.

---

## 8. Teste destrutivo de autorrecuperação e integridade criptográfica SHA-256

```powershell
# 1) Verify SHA-256 hashes of all deployed scripts/binaries against fortress.manifest.json
powershell.exe -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Verify -TargetDir C:\AdGuardHome

# Compare AdGuardHome.exe hash against baseline record
(Get-FileHash C:\AdGuardHome\AdGuardHome.exe -Algorithm SHA256).Hash
Get-Content C:\AdGuardHome\data\adguard-home.sha256

# 2) Manually kill SnortIDS and watch watchdog.log recover it automatically (< 40 s)
Stop-Service SnortIDS -Force
Get-Content C:\AdGuardHome\watchdog.log -Tail 10 -Wait
```

* Em **30–40 segundos**, `watchdog.log` deve registrar a interrupção e reiniciar `SnortIDS` automaticamente (`Ctrl+C` sai de `-Wait`). Você pode realizar o mesmo teste destrutivo com `Stop-Service tor -Force` e observar `watchdog.ps1` restaurá-lo após duas sondas `9050` malsucedidas.

---

## Atualização v2.2.9

Esta tradução é baseada na versão 2.2.3 guardada no backup local. As novidades 2.2.4–2.2.9 (instalador verificado por SHA-256/Authenticode, notificações Snort fail-closed via Tor, failsafe DNS tolerante, 55 regras Snort e 12 idiomas) estão em [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
