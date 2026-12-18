# Verificação de confiança zero: Para verificar que nada é falso

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

Para ter certeza técnica de que **A Fortaleza** Está protegendo pacotes reais e não está apenas mostrando mensagens verdes ou respondendo do cache, mas apenas uma verificação interna: combina um repositório automatizado suites com **8 testes empíricos externos e destrutivos** de **PowerShell como Administrador**.

---

## 0. Suites automatizadas + simulação de queda real

Primeiro execute as suítes incluídas, adicionando `-TestRecovery` à verificação de Snort para parar `SnortIDS` deliberadamente e medir sua recuperação automática pelo cão de guarda:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

A partir daqui, execute os testes independentes **8** seguindo para validar a realidade física do sistema sem atos de fé.

---

## 1. Teste de firewall negativo: forçando um vazamento de DNS (tem que falhar)

Se o firewall WFP realmente bloqueia vazamentos fora do AdGuard, qualquer tentativa direta de DNS público ou DoT / DoH fora do **tem que perder**:

```powershell
# 1) Consulta DNS UDP directa saltandose AdGuard -> DEBE agotar tiempo o fallar
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) DNS-over-TLS saliente directo (puerto 853 TCP) -> TcpTestSucceeded DEBE ser False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) DoH directo hacia una IP publica conocida (443) -> DEBE fallar / expirar
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* O que o **mostra:** confirma que `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` e `AdGuard_Block_Outbound_DOH_IPs_TCP` são aplicados ao kernel e cortam qualquer batida. Se o `8.8.8.8` respondeu com um IP válido, houve um vazamento.

---

## 2. Propriedade de porta exclusiva 53 e zero conexões externas diretas do AdGuard

```powershell
# Quien escucha en el puerto 53 UDP (solo debe aparecer AdGuardHome en 127.0.0.1 y ::1)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Conexiones TCP activas abiertas por AdGuardHome (NO debe haber IPs externas en 53, 443 ni 853)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* O que o **mostra: A** garante que a `SharedAccess` (`svchost.exe`) não sequestrou o IPv4 `:53` e que o `AdGuardHome.exe` não resolve diretamente para a Internet (`9.9.9.9`, `1.1.1.1`, etc.), mas apenas contra o loopback (`127.0.0.1:5336` ou `5350`).

---

## 3. Tor, `.onion` real e ausência de DNS IPS

```powershell
# Comparar IP real de tu conexion frente a la IP de salida por Tor SOCKS5 (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Resolucion .onion nativa a traves de AdGuard -> Tor DNSPort 5350 (IP sintetica 10.192.0.0/10)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Além disso, abra um oráculo externo como **`https://dnsleaktest.com`** (*Extended Test*) ou **`https://ipleak.net`**:
* **O que mostra:** `check.torproject.org` tem que retornar `"IsTor":true` com um IP diferente do seu domínio de conexão atual `.onion` tem que retornar um IP sintético dentro `10.192.0.0/10` (`AutomapHostsOnResolve`); e servidores DNS detectados pela web externa **nunca** Eles podem pertencer ao seu IAPA doméstico ou seu endereço IP real.

---

## 4. Teste sem cache (passe de memória RAM), DNSSEC real e bloqueio ativo

Como um cache otimista responde ao `0 ms` para domínios conhecidos, ele usa domínios que não podem ser distorcidos pelo cache:

```powershell
# 1) Dominio con firma DNSSEC deliberadamente corrupta -> DEBE fallar (SERVFAIL, sin IP)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Canario DoH bloqueado por reglas de AdGuard -> DEBE devolver NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Subdominio aleatorio inedito (imposible que estuviera cacheado)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Digite `http://127.0.0.1:3000` - > **Registro de Consulta**: você verá o domínio aleatório recém-gerado sendo roteado por `127.0.0.1:5336` e `use-application-dns.net` bloqueado. Se o `dnssec-failed.org` devolvesse IP, a validação do DNSSEC não estaria realizando.

---

## 5. Verifique se os navegadores não entram no sistema com seu próprio DoH

* Na **Chrome / Edge / Bravo**: Abrir `chrome://policy`, `edge://policy` ou `brave://policy` e confirmar que `DnsOverHttpsMode` aparece aplicado com **`off`** valor.
* No **Firefox**: entrou em `about:config` e verificou que `network.trr.mode` era válido para `0` ou `5` (delegando a resolução AdGuard Home do sistema).

---

## 6. Processos ativos, drivers paralelos (`Npcap` + `WinDivert`) e logs vivos

```powershell
# Procesos Node vivos (Centinela AI, Decoy DNS y Puente DoH/Tor)
Get-CimInstance Win32_Process -Filter "Name='node.exe'" |
  Select-Object ProcessId, CommandLine

# Coexistencia de drivers kernel sin conflicto
Get-CimInstance Win32_SystemDriver |
  Where-Object { $_.Name -in @('npcap', 'WinDivert') } |
  Select-Object Name, State, Status

# Comprobar actividad reciente real con marcas de tiempo actuales
Get-Content C:\AdGuardHome\logs\decoy.log -Tail 5
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 5
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

* **O que mostra:** `npcap` e `WinDivert` têm de ser mostrados simultaneamente como `Running`; `decoy.log` deve mostrar ruído recente com *jitter* de `20–55 s` e `watchdog.heartbeat` Atualizar cada ~ `30 s` (`< 120 s`).

---

## 7. Captura Reactual de Snort IRS, crescimento `alert.ids` e alerta DPAPI via Tor

Não verifique apenas o estado do `Running` para o `SnortIDS`: dispara um novo evento real em sua rede física e verifica o exato aumento de bytes e a chegada de notificação cifrada:

```powershell
$log = 'C:\Snort\log\alert.ids'
$antes = if (Test-Path $log) { (Get-Item $log).Length } else { 0 }

# Ping ICMP real a tu router (dispara SID 1000010 en el adaptador fisico)
$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
ping.exe -n 2 $gw | Out-Null
Start-Sleep -Seconds 2

$despues = (Get-Item $log).Length
Write-Host "alert.ids: $antes -> $despues bytes"
Get-Content $log -Tail 5

# Confirmar secreto DPAPI cifrado en notify.env (no en claro) y probar envio real ntfy
Get-Content C:\Snort\etc\notify.env
powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
```

* O que o **mostra:** `alert.ids` aumenta seu tamanho ao mesmo tempo com o tempo do equipamento, `notify.env` armazena a URL criptografada com o prefixo `DPAPI:` (`LocalMachine`) e recebe para o seu dispositivo a notificação enviada através de Tor SOCKS5.

---

## 8. Um teste destrutivo de auto-recuperação e integridade

```powershell
# 1) Validar hashes SHA-256 de todos los scripts y binarios frente a fortress.manifest.json
powershell.exe -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Verify -TargetDir C:\AdGuardHome

# Comparar hash del binario AdGuardHome.exe frente al registro base
(Get-FileHash C:\AdGuardHome\AdGuardHome.exe -Algorithm SHA256).Hash
Get-Content C:\AdGuardHome\data\adguard-home.sha256

# 2) Parar SnortIDS manualmente y observar la recuperacion automatica del Watchdog (< 40 s)
Stop-Service SnortIDS -Force
Get-Content C:\AdGuardHome\watchdog.log -Tail 10 -Wait
```

* Em menos de **30-40 segundos**, `watchdog.log` deve registrar a queda e reativar `SnortIDS` em si (`Ctrl+C` para deixar `-Wait`). Também pode testar o `Stop-Service tor -Force` e confirmar que o `watchdog.ps1` o levanta após detectar 2 falhas consecutivas na porta do `9050`.
