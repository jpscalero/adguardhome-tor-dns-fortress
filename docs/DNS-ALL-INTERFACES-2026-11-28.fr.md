# DNS à toutes les interfaces (IPv4 / IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**Date:** 2026-11-28
Mise à jour de **:** 2026-11-30
**Portée:** Windows 11, AdGuard Home + Tor + DoH / Tor pont

> **Statut actuel:** cet ordinateur a IPv6 désactivé par la politique
> (`DisabledComponents=255`) et il n'y a pas d'adresse IPv6 aux interfaces. Pour
> que la configuration active est IPv4 `127.0.0.1`; les instructions IPv6
> ce document ne s'applique que si la pile IPv6 est activée.

## Problème

La forteresse n'a fixé qu'IPv4 `127.0.0.1`. Le WIFI a préservé le DNS de
routeur (`192.168.0.1`) et plusieurs interfaces, y compris le WiFi virtuel,
Bluetooth, adaptateurs déconnectés et seul adaptateur d'auberge de VirtualBox,
Ils ont tenu l'Ipv6 `fec0:0:0:ffff::1/2/3` DNS. Ça laisse un chemin
Une connexion pourrait résoudre en dehors d'AdGuard.

## Champ d'application

* * toutes les interfaces avec au moins une
ou adresse IPv6 * *, même si elles sont déconnectées. Cela comprend:

- Ethernet et WiFi.
- Adaptateurs virtuels et cachés, tels que les interfaces WiFi virtuelles.
- Bluetooth.
- Adaptateurs connectés avec direction locale Link.

Chaque interface reçoit:

- IPv4: `127.0.0.1` (toujours).
- IPv6: `::1` seulement si la pile IPv6 est activée. avec
`DisabledComponents=255` ne touche pas IPv6 car il n'y a pas d'adresse à utiliser.

La pseudo-interface loopback est exclue car ce n'est pas une sortie réseau. Les
les interfaces sans adresse IP (WAN Miniport, Teredo, etc.) ne sont pas touchées.

## Changements

| Ficéron | Changement |
|---|---|
| `scripts/failsafe-dns.ps1` | Maintient IPv4 à toutes les interfaces sans boucle avec IP et ajoute IPv6 `::1` si activé inclut une connexion Wi-Fi gratuite. |
| `scripts/install_fortress.ps1` | Appliquer `127.0.0.1` et, si IPv6 est activé, `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` applique IPv4 et, le cas échéant, IPv6 aux interfaces IP. |
| `scripts/test_fortress.ps1` | Test 17 nécessite IPv4 `127.0.0.1` avec IPv6 activé nécessite également `::1`, écouter `::1:53` et la consultation réelle. |

## Application manuelle

Sur une console **haute**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

Failsafe ne change que si AdGuard répond. Si AdGuard ne répond pas,
passer en mode d'urgence afin d'éviter de laisser des équipements sans réseau.

## Vérification

### 1. Configuration de l'interface

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Résultat escompté: Chaque interface sans boucle avec des écrans IP `127.0.0.1` pour
IPv4 et, si IPv6 est activé, `::1`. `192.168.0.1` et
`fec0:...` à une interface IP. Sur cet ordinateur IPv6 il est désactivé aussi bien
Seul IPv4 est requis.

### 2. AdGuard écoute à IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

`127.0.0.1` devrait apparaître et si IPv6 a été activé, de même `::1`. le processus
Le propriétaire devrait être `AdGuardHome`.

### 3. Consultation des deux protocoles

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

La consultation IPv4 devrait renvoyer une réponse A sans quitter l'équipement. Les
La vérification IPv6 ne s'applique que si la pile IPv6 est activée.

### 4. Suite complète

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Cochez 17 devrait afficher IPv4 comme à droite et si IPv6 est activé,
Aussi `::1`:

```text
[17] DNS real de Windows apunta a la fortaleza en IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Résultats des essais

Vérifiez 2026-11-30: les 6 interfaces sans boucle avec l'utilisation IP
`127.0.0.1` IPv6 est désactivé par la politique et il n'y a pas d'adresse IPv6
L'équipe. La suite complète passe 23 / 23 avec contrôle 17 adapté à ce
État.

## Limites

- **Loopback:** est exclu de la configuration. Ce n'est pas une sortie.
- Interfaces **sans IP:** ne peut pas être touché car ils ne peuvent pas être résolus.
- VPN **:** un VPN peut appliquer son propre DNS en se connectant. Si c'est le cas, nous devons
examinez vos paramètres ou ajoutez une exclusion explicite.
- Mode d'urgence **:** si AdGuard arrête de répondre, Failsecure met IPv4
public pour récupérer le réseau et désactiver les règles anti-évasion. C'est un moyen
récupération, pas état normal.
- Réseaux uniquement IPv6 de **:** nécessite IPv6 activé et un IPv6 accessible en amont
Le profil actuel utilise le pont local DoH / Tor ou Tor DNSPort pour IPv4.
- **IPv6 désactivé:** n'est pas configuré `::1` parce qu'il n'y a pas de direction
IPv6 utilisable Aucune évasion de ce protocole.

## Réversion

Pour renvoyer les adaptateurs au DNS automatique:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

Alors, si vous devez maintenir la forteresse, appliquez à nouveau la sécurité et
Pour régénérer le manifeste d'intégrité:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```
