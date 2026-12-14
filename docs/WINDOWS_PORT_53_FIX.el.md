# 🛠️ Οριστική λύση στη σύγκρουση της θύρας 53 στα Windows 11 / 10

[English](WINDOWS_PORT_53_FIX.en.md) · [Español](WINDOWS_PORT_53_FIX.md) · [Français](WINDOWS_PORT_53_FIX.fr.md) · [Deutsch](WINDOWS_PORT_53_FIX.de.md) · [Português](WINDOWS_PORT_53_FIX.pt.md) · [Italiano](WINDOWS_PORT_53_FIX.it.md) · [Polski](WINDOWS_PORT_53_FIX.pl.md) · [Русский](WINDOWS_PORT_53_FIX.ru.md) · [中文](WINDOWS_PORT_53_FIX.zh.md) · [العربية](WINDOWS_PORT_53_FIX.ar.md) · [Ελληνικά](WINDOWS_PORT_53_FIX.el.md) · [Svenska](WINDOWS_PORT_53_FIX.sv.md)

## Το πρόβλημα

Όταν εγκαθιστάτε έναν τοπικό διακομιστή DNS όπως το **AdGuard Home**, το **Pi-hole** ή το **Unbound** σε Windows 11 ή Windows 10, είναι πολύ συχνό ο διακομιστής να μην μπορεί να ακούει στο `0.0.0.0:53` ή στο `127.0.0.1:53` με UDP, ή τα αιτήματα να απορρίπτονται σιωπηλά και να εμφανίζονται στο πρόγραμμα περιήγησης σφάλματα όπως:
```text
DNS_PROBE_POSSIBLE
DNS_PROBE_FINISHED_BAD_CONFIG
```

### Γιατί συμβαίνει;
1. **Η υπηρεσία `SharedAccess` (Κοινή χρήση σύνδεσης στο Internet / ICS)**:
   * Τα Windows 11 περιλαμβάνουν ενσωματωμένο διακομιστή μεσολάβησης DNS στη βιβλιοθήκη `ipnathlp.dll` (Internet Protocol NAT Helper).
   * Η υπηρεσία καταλαμβάνει το `0.0.0.0:53 UDP` με τη σημαία `SO_EXCLUSIVEADDRUSE`.
2. **Επίμονη επανεκκίνηση από Hyper-V / WSL / HNS**:
   * Ακόμη και αν απενεργοποιήσετε την υπηρεσία με `sc config SharedAccess start= disabled`, η **Υπηρεσία δικτύου κεντρικού υπολογιστή (`hns`)** ή το προεπιλεγμένο switch του Hyper-V (`vEthernet Default Switch`) έχουν ενεργοποιητές συμβάντων RPC που επανεκκινούν αυτόματα το `SharedAccess` και το επαναφέρουν σε `DEMAND_START`.
3. **Η σύγκρουση υποδοχών στα Windows**:
   * Όταν το `svchost.exe` έχει δεσμεύσει το `0.0.0.0:53`, καμία άλλη εφαρμογή δεν μπορεί να δεθεί στο `127.0.0.1:53` σε IPv4.
   * Το AdGuard Home αναγκάζεται να ακούει μόνο στο `[::]:53` (IPv6). Έτσι όλες οι εφαρμογές και τα προγράμματα περιήγησης IPv4 μένουν χωρίς επίλυση DNS ή κολλάνε στον παλιό μεσολαβητή του ICS.

---

## Η τεχνική λύση που εφαρμόζεται (μη καταστροφική)

### 1. Εγγενής απενεργοποίηση του μεσολαβητή DNS στο `ipnathlp.dll`
Μέσω των παραμέτρων μητρώου των Windows που ελέγχουν τον ακροατή DNS του ICS, απενεργοποιείται το υποσύστημα DNS χωρίς αλλαγή στα δυαδικά αρχεία ή τους οδηγούς του συστήματος:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNS' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNSMcast' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'DnsDoneNotification' -Value 1 -Type DWord
```

### 2. Αφαίρεση των ενεργοποιητών RPC
Για να μην επανεκκινούν την υπηρεσία συμβάντα δικτύου ή Hyper-V:
```cmd
sc.exe triggerinfo SharedAccess delete
sc.exe failure SharedAccess reset= 0 actions= ""
sc.exe config SharedAccess start= disabled
```

### 3. Ρητή δέσμευση στο AdGuard Home (`AdGuardHome.yaml`)
Αντί για `0.0.0.0`, ορίζονται ρητές διεπαφές:
```yaml
dns:
  bind_hosts:
    - 127.0.0.1
    - '::1'
  port: 53
```

### 4. Επαλήθευση
Ελέγξτε ότι η θύρα 53 ανήκει αποκλειστικά στο `AdGuardHome.exe`:
```powershell
Get-NetUDPEndpoint -LocalPort 53 | Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Process'; E={(Get-Process -Id $_.OwningProcess).ProcessName}}
```
Αναμενόμενο αποτέλεσμα:
```text
LocalAddress LocalPort OwningProcess Process
------------ --------- ------------- -------
127.0.0.1           53          3628 AdGuardHome
::1                 53          3628 AdGuardHome
```

---

## 🔄 Αναστρεψιμότητα και επαναφορά συστήματος

Αν κάποια στιγμή χρειαστεί να αναιρέσετε αυτές τις αλλαγές για να χρησιμοποιήσετε τη λειτουργία των Windows «Ζώνη με κινητή ασύρματη κάλυψη» ή να μοιραστείτε το Internet με άλλους προσαρμογείς:

### Επαναφορά παραμέτρων SharedAccess:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 1 -Type DWord
sc.exe config SharedAccess start= demand
```

### Επαναφορά του `ServiceDll` (αν άλλαξε σε παλαιότερες εκδόσεις):
Οι πρώιμες εκδόσεις αυτού του οδηγού ανέφεραν αλλαγή του `ServiceDll` σε `ipnathlp.dll.disabled`. **Αυτή η πρακτική αποθαρρύνεται και αφαιρέθηκε από τον επίσημο εγκαταστάτη**, γιατί δεν χρειάζεται μετά τη ρύθμιση `IcsDnsEnabled=0`. Αν το σύστημά σας άλλαξε παλαιότερα, μπορείτε να επαναφέρετε την αρχική τιμή εκτελώντας PowerShell ως Διαχειριστής:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'ServiceDll' -Value '%SystemRoot%\System32\ipnathlp.dll' -Type ExpandString
```
