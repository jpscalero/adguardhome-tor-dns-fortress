# 🛠️ Solution définitive au conflit du port 53 sous Windows 11 / 10

[English](WINDOWS_PORT_53_FIX.en.md) · [Español](WINDOWS_PORT_53_FIX.md) · [Français](WINDOWS_PORT_53_FIX.fr.md) · [Deutsch](WINDOWS_PORT_53_FIX.de.md) · [Português](WINDOWS_PORT_53_FIX.pt.md) · [Italiano](WINDOWS_PORT_53_FIX.it.md) · [Polski](WINDOWS_PORT_53_FIX.pl.md) · [Русский](WINDOWS_PORT_53_FIX.ru.md) · [中文](WINDOWS_PORT_53_FIX.zh.md) · [العربية](WINDOWS_PORT_53_FIX.ar.md) · [Ελληνικά](WINDOWS_PORT_53_FIX.el.md) · [Svenska](WINDOWS_PORT_53_FIX.sv.md)

## Le problème

Quand vous installez un serveur DNS local comme **AdGuard Home**, **Pi-hole** ou **Unbound** sous Windows 11 ou Windows 10, il est très fréquent que le serveur ne puisse pas écouter sur `0.0.0.0:53` ou `127.0.0.1:53` en UDP, ou que les requêtes soient rejetées sans message, ce qui produit des erreurs dans le navigateur du type :
```text
DNS_PROBE_POSSIBLE
DNS_PROBE_FINISHED_BAD_CONFIG
```

### Pourquoi cela arrive-t-il ?
1. **Le service `SharedAccess` (Partage de connexion Internet / ICS)** :
   * Windows 11 inclut un proxy DNS intégré dans la bibliothèque `ipnathlp.dll` (Internet Protocol NAT Helper).
   * Ce service s'approprie `0.0.0.0:53 UDP` avec l'indicateur `SO_EXCLUSIVEADDRUSE`.
2. **Redémarrage persistant par Hyper-V / WSL / HNS** :
   * Même si vous désactivez le service avec `sc config SharedAccess start= disabled`, le **service de réseau hôte (`hns`)** ou le commutateur par défaut de Hyper-V (`vEthernet Default Switch`) possèdent des déclencheurs d'événements RPC qui réactivent automatiquement `SharedAccess` en le remettant à `DEMAND_START`.
3. **Le conflit de sockets sous Windows** :
   * Quand `svchost.exe` a réservé `0.0.0.0:53`, aucune autre application ne peut se lier à `127.0.0.1:53` en IPv4.
   * AdGuard Home est alors forcé d'écouter uniquement sur `[::]:53` (IPv6), ce qui laisse toutes les applications et navigateurs IPv4 sans résolution DNS ou bloqués dans l'ancien proxy ICS.

---

## La solution technique appliquée (non destructive)

### 1. Désactivation native du proxy DNS dans `ipnathlp.dll`
Par les paramètres du registre Windows qui gouvernent l'écouteur DNS de ICS, le sous-composant DNS est désactivé sans modifier les binaires ni les pilotes du système :
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNS' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNSMcast' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'DnsDoneNotification' -Value 1 -Type DWord
```

### 2. Suppression des déclencheurs RPC
Pour éviter que des événements réseau ou Hyper-V réactivent le service :
```cmd
sc.exe triggerinfo SharedAccess delete
sc.exe failure SharedAccess reset= 0 actions= ""
sc.exe config SharedAccess start= disabled
```

### 3. Affectation explicite dans AdGuard Home (`AdGuardHome.yaml`)
Au lieu de `0.0.0.0`, les interfaces explicites sont configurées :
```yaml
dns:
  bind_hosts:
    - 127.0.0.1
    - '::1'
  port: 53
```

### 4. Vérification
Vérifiez que le port 53 appartient exclusivement à `AdGuardHome.exe` :
```powershell
Get-NetUDPEndpoint -LocalPort 53 | Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Process'; E={(Get-Process -Id $_.OwningProcess).ProcessName}}
```
Résultat attendu :
```text
LocalAddress LocalPort OwningProcess Process
------------ --------- ------------- -------
127.0.0.1           53          3628 AdGuardHome
::1                 53          3628 AdGuardHome
```

---

## 🔄 Réversibilité et restauration du système

Si vous devez un jour annuler ces changements pour utiliser la fonction native de Windows « Zone avec couverture sans fil mobile » ou partager Internet avec d'autres adaptateurs :

### Restaurer les paramètres de SharedAccess :
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 1 -Type DWord
sc.exe config SharedAccess start= demand
```

### Restauration de `ServiceDll` (si elle a été modifiée dans des versions antérieures) :
Les premières versions de ce guide proposaient de remplacer `ServiceDll` par `ipnathlp.dll.disabled`. **Cette pratique a été déconseillée et supprimée de l'installateur officiel**, car elle est inutile une fois `IcsDnsEnabled=0` configuré. Si votre système a été modifié auparavant, vous pouvez restaurer la valeur d'origine en exécutant dans PowerShell comme Administrateur :
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'ServiceDll' -Value '%SystemRoot%\System32\ipnathlp.dll' -Type ExpandString
```
