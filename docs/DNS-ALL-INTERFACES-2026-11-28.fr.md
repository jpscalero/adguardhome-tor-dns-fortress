# DNS sur toutes les interfaces (IPv4/IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**Date :** 2026-11-28
**Mise à jour :** 2026-11-30
**Périmètre :** Windows 11, AdGuard Home + Tor + pont DoH/Tor

> **État actuel :** cette machine a IPv6 désactivé par stratégie
> (`DisabledComponents=255`) et aucune adresse IPv6 n'est présente sur les interfaces.
> C'est pourquoi la configuration active utilise IPv4 `127.0.0.1` ; les
> instructions IPv6 de ce document ne s'appliquent que si la pile IPv6 est activée.

## Problème

La forteresse ne fixait que l'adresse IPv4 `127.0.0.1`. Le Wi-Fi conservait le DNS
du routeur (`192.168.0.1`) et plusieurs interfaces, notamment le Wi-Fi virtuel, le
Bluetooth, les cartes déconnectées et la carte réseau hôte uniquement de VirtualBox,
conservaient les serveurs DNS IPv6 `fec0:0:0:ffff::1/2/3`. Cela laissait un chemin
permettant à une connexion d'effectuer une résolution en dehors d'AdGuard.

## Périmètre appliqué

**Chaque interface non-boucle locale disposant d'au moins une adresse IPv4 ou IPv6**
est configurée, même si elle est déconnectée. Cela inclut :

- Ethernet et Wi-Fi.
- Les cartes virtuelles et cachées, telles que les interfaces Wi-Fi virtuelles.
- Bluetooth.
- Les cartes déconnectées disposant d'une adresse lien-local.

Chaque interface reçoit :

- IPv4 : `127.0.0.1` (toujours).
- IPv6 : `::1` uniquement si la pile IPv6 est activée. Avec `DisabledComponents=255`,
  IPv6 est laissé tel quel car il n'y a aucune adresse utilisable.

La pseudo-interface de boucle locale est exclue car elle ne constitue pas une sortie réseau.
Les interfaces sans adresse IP (WAN Miniport, Teredo, etc.) ne sont pas modifiées.

## Modifications

| Fichier | Modification |
|---|---|
| `scripts/failsafe-dns.ps1` | Maintient IPv4 sur chaque interface non-boucle locale dotée d'une IP et ajoute IPv6 `::1` si activé ; inclut le Wi-Fi déconnecté. |
| `scripts/install_fortress.ps1` | Applique `127.0.0.1` et, si IPv6 est activé, `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` applique IPv4 et, le cas échéant, IPv6 aux interfaces dotées d'une IP. |
| `scripts/test_fortress.ps1` | Le contrôle 17 exige IPv4 `127.0.0.1` ; avec IPv6 activé, il exige également `::1`, l'écoute sur `::1:53` et une requête réelle. |

## Application manuelle

Dans une console **avec élévation de privilèges** :

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

Le mécanisme de sécurité ne modifie le DNS que si AdGuard répond. Si AdGuard ne
répond pas, il passe en mode d'urgence afin de ne pas laisser la machine sans réseau.

## Vérification

### 1. Configuration par interface

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Résultat attendu : chaque interface non-boucle locale dotée d'une IP affiche
`127.0.0.1` pour IPv4 et, si IPv6 est activé, `::1`. Aucune adresse `192.168.0.1`
ou `fec0:...` ne doit subsister sur une interface disposant d'une IP. Sur cette
machine, IPv6 est désactivé, seul IPv4 est donc requis.

### 2. AdGuard écoute sur IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

`127.0.0.1` doit apparaître et, si IPv6 est activé, `::1` également ; le processus
propriétaire doit être `AdGuardHome`.

### 3. Requête réelle sur les deux protocoles

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

La requête IPv4 doit renvoyer une réponse A sans quitter la machine. La requête IPv6
ne s'applique que si la pile IPv6 est activée.

### 4. Suite complète

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Le contrôle 17 doit afficher IPv4 comme correct et, si IPv6 est activé, `::1` également :

```text
[17] Real Windows DNS points to the fortress over IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Résultat de la vérification

Vérifié le 2026-11-30 : les six interfaces non-boucle locale dotées d'une IP utilisent
`127.0.0.1` ; IPv6 est désactivé par stratégie et il n'y a aucune adresse IPv6 sur
la machine. La suite complète réussit à 23/23 avec le contrôle 17 adapté à cet état.

## Limites

- **Boucle locale :** exclue de la configuration ; ce n'est pas une route de sortie.
- **Interfaces sans IP :** non modifiées car elles ne peuvent pas effectuer de résolution.
- **VPN :** un VPN peut imposer son propre DNS lors de la connexion. Si cela se produit,
  vérifiez sa configuration ou ajoutez une exclusion explicite.
- **Mode d'urgence :** si AdGuard cesse de répondre, le mécanisme de sécurité définit
  une adresse IPv4 publique pour rétablir le réseau et désactive les règles anti-fuite.
  Il s'agit d'un mode de récupération, pas de l'état normal.
- **Réseaux IPv6 uniquement :** ils nécessitent l'activation d'IPv6 et un serveur en
  amont IPv6 joignable ; le profil actuel utilise le pont DoH/Tor local ou le DNSPort
  de Tor sur IPv4.
- **IPv6 désactivé :** `::1` n'est pas configuré car il n'existe aucune adresse IPv6
  utilisable ; il n'y a pas de fuite via ce protocole.

## Retour en arrière

Pour remettre les cartes réseau en DNS automatique :

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

Ensuite, si vous souhaitez conserver la forteresse, appliquez de nouveau le mécanisme
de sécurité et régénérez le manifeste d'intégrité :

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

---

## Mise à jour v2.2.9

Cette traduction est basée sur la version 2.2.3 conservée dans la sauvegarde locale. Les nouveautés 2.2.4–2.2.9 (installateur vérifié SHA-256/Authenticode, notifications Snort fail-closed via Tor, failsafe DNS tolérant, 55 règles Snort et 12 langues) sont détaillées dans [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
