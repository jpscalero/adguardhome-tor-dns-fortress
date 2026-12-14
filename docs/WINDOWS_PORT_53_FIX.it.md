# 🛠️ Soluzione definitiva al conflitto della porta 53 in Windows 11 / 10

[English](WINDOWS_PORT_53_FIX.en.md) · [Español](WINDOWS_PORT_53_FIX.md) · [Français](WINDOWS_PORT_53_FIX.fr.md) · [Deutsch](WINDOWS_PORT_53_FIX.de.md) · [Português](WINDOWS_PORT_53_FIX.pt.md) · [Italiano](WINDOWS_PORT_53_FIX.it.md) · [Polski](WINDOWS_PORT_53_FIX.pl.md) · [Русский](WINDOWS_PORT_53_FIX.ru.md) · [中文](WINDOWS_PORT_53_FIX.zh.md) · [العربية](WINDOWS_PORT_53_FIX.ar.md) · [Ελληνικά](WINDOWS_PORT_53_FIX.el.md) · [Svenska](WINDOWS_PORT_53_FIX.sv.md)

## Il problema

Quando si installa un server DNS locale come **AdGuard Home**, **Pi-hole** o **Unbound** in Windows 11 o Windows 10, è molto frequente che il server non riesca ad ascoltare su `0.0.0.0:53` o `127.0.0.1:53` in UDP, oppure che le richieste vengano scartate senza avviso, producendo errori nel browser come:
```text
DNS_PROBE_POSSIBLE
DNS_PROBE_FINISHED_BAD_CONFIG
```

### Perché accade?
1. **Il servizio `SharedAccess` (Condivisione connessione Internet / ICS)**:
   * Windows 11 include un proxy DNS integrato nella libreria `ipnathlp.dll` (Internet Protocol NAT Helper).
   * Questo servizio si appropria di `0.0.0.0:53 UDP` con il flag `SO_EXCLUSIVEADDRUSE`.
2. **Riavvio persistente per Hyper-V / WSL / HNS**:
   * Anche se disattivi il servizio con `sc config SharedAccess start= disabled`, il **Servizio di rete host (`hns`)** o lo switch predefinito di Hyper-V (`vEthernet Default Switch`) hanno trigger di eventi RPC che riattivano automaticamente `SharedAccess` riportandolo a `DEMAND_START`.
3. **Il conflitto di socket in Windows**:
   * Quando `svchost.exe` ha riservato `0.0.0.0:53`, nessun'altra applicazione può associarsi a `127.0.0.1:53` in IPv4.
   * AdGuard Home è costretto ad ascoltare solo su `[::]:53` (IPv6), lasciando tutte le applicazioni e i browser IPv4 senza risoluzione DNS o bloccati nel vecchio proxy di ICS.

---

## La soluzione tecnica applicata (non distruttiva)

### 1. Disattivazione nativa del proxy DNS in `ipnathlp.dll`
Tramite i parametri del registro di Windows che governano il listener DNS di ICS, si disattiva il sottocomponente DNS senza modificare i binari né i driver di sistema:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNS' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNSMcast' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'DnsDoneNotification' -Value 1 -Type DWord
```

### 2. Rimozione dei trigger RPC
Per evitare che eventi di rete o di Hyper-V riattivino il servizio:
```cmd
sc.exe triggerinfo SharedAccess delete
sc.exe failure SharedAccess reset= 0 actions= ""
sc.exe config SharedAccess start= disabled
```

### 3. Assegnazione esplicita in AdGuard Home (`AdGuardHome.yaml`)
Invece di `0.0.0.0`, si configurano le interfacce esplicite:
```yaml
dns:
  bind_hosts:
    - 127.0.0.1
    - '::1'
  port: 53
```

### 4. Verifica
Controlla che la porta 53 appartenga solo a `AdGuardHome.exe`:
```powershell
Get-NetUDPEndpoint -LocalPort 53 | Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Process'; E={(Get-Process -Id $_.OwningProcess).ProcessName}}
```
Risultato atteso:
```text
LocalAddress LocalPort OwningProcess Process
------------ --------- ------------- -------
127.0.0.1           53          3628 AdGuardHome
::1                 53          3628 AdGuardHome
```

---

## 🔄 Reversibilità e ripristino del sistema

Se in qualche momento devi annullare queste modifiche per usare la funzione nativa di Windows "Zona con copertura wireless mobile" o condividere Internet con altri adattatori:

### Ripristinare i parametri di SharedAccess:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 1 -Type DWord
sc.exe config SharedAccess start= demand
```

### Ripristino di `ServiceDll` (se è stato modificato in versioni precedenti):
Le prime versioni di questa guida indicavano di cambiare `ServiceDll` in `ipnathlp.dll.disabled`. **Questa pratica è stata sconsigliata e rimossa dall'installer ufficiale**, perché non serve dopo aver impostato `IcsDnsEnabled=0`. Se il tuo sistema è stato modificato in passato, puoi ripristinare il valore originale eseguendo in PowerShell come Amministratore:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'ServiceDll' -Value '%SystemRoot%\System32\ipnathlp.dll' -Type ExpandString
```
