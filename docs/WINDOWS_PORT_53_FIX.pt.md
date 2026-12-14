# 🛠️ Solução definitiva para o conflito da porta 53 no Windows 11 / 10

[English](WINDOWS_PORT_53_FIX.en.md) · [Español](WINDOWS_PORT_53_FIX.md) · [Français](WINDOWS_PORT_53_FIX.fr.md) · [Deutsch](WINDOWS_PORT_53_FIX.de.md) · [Português](WINDOWS_PORT_53_FIX.pt.md) · [Italiano](WINDOWS_PORT_53_FIX.it.md) · [Polski](WINDOWS_PORT_53_FIX.pl.md) · [Русский](WINDOWS_PORT_53_FIX.ru.md) · [中文](WINDOWS_PORT_53_FIX.zh.md) · [العربية](WINDOWS_PORT_53_FIX.ar.md) · [Ελληνικά](WINDOWS_PORT_53_FIX.el.md) · [Svenska](WINDOWS_PORT_53_FIX.sv.md)

## O problema

Ao instalar um servidor DNS local como **AdGuard Home**, **Pi-hole** ou **Unbound** no Windows 11 ou Windows 10, é muito frequente que o servidor não consiga escutar em `0.0.0.0:53` ou `127.0.0.1:53` por UDP, ou que os pedidos sejam descartados em silêncio, o que produz erros no navegador como:
```text
DNS_PROBE_POSSIBLE
DNS_PROBE_FINISHED_BAD_CONFIG
```

### Porque ocorre?
1. **O serviço `SharedAccess` (Partilha de ligação à Internet / ICS)**:
   * O Windows 11 inclui um proxy DNS integrado na biblioteca `ipnathlp.dll` (Internet Protocol NAT Helper).
   * Este serviço toma `0.0.0.0:53 UDP` com o indicador `SO_EXCLUSIVEADDRUSE`.
2. **Reinício persistente por Hyper-V / WSL / HNS**:
   * Mesmo que desative o serviço com `sc config SharedAccess start= disabled`, o **Serviço de Rede do Anfitrião (`hns`)** ou o comutador predefinido do Hyper-V (`vEthernet Default Switch`) têm acionadores de eventos RPC que reativam automaticamente o `SharedAccess` e voltam a pô-lo em `DEMAND_START`.
3. **O conflito de sockets no Windows**:
   * Quando `svchost.exe` tem reservado `0.0.0.0:53`, nenhuma outra aplicação se pode ligar a `127.0.0.1:53` em IPv4.
   * O AdGuard Home é obrigado a escutar apenas em `[::]:53` (IPv6), o que deixa todas as aplicações e navegadores IPv4 sem resolução DNS ou presos no proxy antigo do ICS.

---

## A solução técnica aplicada (não destrutiva)

### 1. Desativação nativa do proxy DNS em `ipnathlp.dll`
Através dos parâmetros do registo do Windows que governam o listener DNS do ICS, desativa-se o subcomponente DNS sem alterar os binários nem os controladores do sistema:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNS' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNSMcast' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'DnsDoneNotification' -Value 1 -Type DWord
```

### 2. Remoção dos acionadores RPC
Para evitar que eventos de rede ou do Hyper-V reativem o serviço:
```cmd
sc.exe triggerinfo SharedAccess delete
sc.exe failure SharedAccess reset= 0 actions= ""
sc.exe config SharedAccess start= disabled
```

### 3. Atribuição explícita no AdGuard Home (`AdGuardHome.yaml`)
Em vez de `0.0.0.0`, configuram-se as interfaces explícitas:
```yaml
dns:
  bind_hosts:
    - 127.0.0.1
    - '::1'
  port: 53
```

### 4. Verificação
Confirme que a porta 53 pertence em exclusivo ao `AdGuardHome.exe`:
```powershell
Get-NetUDPEndpoint -LocalPort 53 | Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Process'; E={(Get-Process -Id $_.OwningProcess).ProcessName}}
```
Resultado esperado:
```text
LocalAddress LocalPort OwningProcess Process
------------ --------- ------------- -------
127.0.0.1           53          3628 AdGuardHome
::1                 53          3628 AdGuardHome
```

---

## 🔄 Reversibilidade e restauro do sistema

Se em algum momento precisar de reverter estas alterações para usar a função nativa do Windows "Zona com cobertura sem fios móvel" ou partilhar Internet com outros adaptadores:

### Restaurar os parâmetros do SharedAccess:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 1 -Type DWord
sc.exe config SharedAccess start= demand
```

### Restauro de `ServiceDll` (se foi alterado em versões anteriores):
Versões iniciais deste guia referiam mudar `ServiceDll` para `ipnathlp.dll.disabled`. **Esta prática foi desaconselhada e removida do instalador oficial**, porque é desnecessária depois de configurar `IcsDnsEnabled=0`. Se o seu sistema foi afetado antes, pode restaurar o valor original executando no PowerShell como Administrador:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'ServiceDll' -Value '%SystemRoot%\System32\ipnathlp.dll' -Type ExpandString
```
