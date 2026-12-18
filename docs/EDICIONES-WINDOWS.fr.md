# Compatibilité par édition de Windows et par Ethernet

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

Ce document explique quels modules de la forteresse sont activés sous **Windows Home, Pro, Education et Enterprise**, ce qui est ignoré sur chacune d'elles et si tout fonctionne lorsque la machine est connectée par **câble Ethernet** plutôt qu'en Wi-Fi.

> **Résumé :** le cœur DNS/Tor/pare-feu/failsafe/watchdog est identique sur toutes les éditions. Ce qui change, c'est le durcissement natif de Windows pouvant être ajouté par-dessus. Home reste sur le profil de base ; Pro, Education et Enterprise ajoutent des modules d'audit et des vérifications, jamais le blocage automatique d'applications.

---

## 1. Comment l'édition est détectée

L'installateur lit l'édition réelle dans le registre Windows et calcule un profil :

```powershell
# See the profile without changing anything
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

La détection utilise :

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`, `DisplayVersion`, `CurrentBuildNumber` et `UBR`
- `[Environment]::Is64BitOperatingSystem`

Éditions reconnues :

| Édition de Windows | EditionID habituel | Profil | Niveau (Tier) |
|---|---|---|---|
| Home / Core / Single Language | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | Home | 1 |
| Pro | `Professional`, `ProfessionalN` | Pro | 2 |
| Pro for Workstations | `ProfessionalWorkstation` | Pro | 2 |
| Pro Education | `ProfessionalEducation` | Pro | 2 |
| Education | `Education`, `EducationN` | Education | 3 |
| Enterprise | `Enterprise`, `EnterpriseN` | Enterprise | 4 |
| Enterprise LTSC | `EnterpriseS`, `EnterpriseSN` | Enterprise | 4 |
| IoT Enterprise | `IoTEnterprise`, `IoTEnterpriseS` | Enterprise | 4 |
| Windows Server | `ServerStandard`, `ServerDatacenter`, etc. | Enterprise | 4 (non pris en charge officiellement) |
| Édition inconnue | — | Home (minimum) | 1 |

`Windows 10` et `Windows 11` sont distingués par le numéro de build (`22000` ou supérieur correspond à Windows 11). La version (`22H2`, `23H2`, `24H2`, `26H2`...) est affichée mais ne modifie pas le profil : ce qui fait foi, c'est l'édition et les capacités réelles du système.

### Forcer un profil

Un profil spécifique peut être demandé pour des tests ou une installation contrôlée :

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

Le forçage **n'invente pas de capacités** : si un Windows Home est forcé en Enterprise, les modules que Home ne prend pas en charge sont toujours ignorés. Le profil forcé décide uniquement quels modules disponibles sont tentés.

De plus, un profil demandé **ne dépasse jamais l'édition réelle** : le `Tier` effectif est plafonné au niveau détecté et le profil s'affiche sous la forme `Enterprise (forced, limited to Advanced)`. De cette façon, chaque machine bloque les profils qui ne lui correspondent pas, même si l'option est passée manuellement :

| Édition réelle | Profils exécutables | Profils plafonnés |
|---|---|---|
| Home | Home (Basique) | Pro, Education et Enterprise |
| Pro | Home et Pro (jusqu'à Avancé) | Education et Enterprise |
| Education | Home, Pro et Education (jusqu'à Education) | Enterprise |
| Enterprise | Tous (jusqu'à Enterprise) | — |

Pour le vérifier sans rien modifier :

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

Sur une machine Home, Pro ou Education, la sortie affichera `EnterpriseReport: Not available on this Windows edition` ainsi qu'un `Tier` plafonné dans l'en-tête du profil.

---

## 2. Matrice des modules

Légende : ✅ appliqué ou vérifié ; — ignoré.

| Module | Home | Pro | Education | Enterprise | Ce qu'il fait |
|---|:---:|:---:|:---:|:---:|---|
| **Cœur DNS/Tor** | ✅ | ✅ | ✅ | ✅ | AdGuard Home, Tor SOCKS5, DoH, `.onion` DNSPort, filtres, cache, pare-feu antifuite, failsafe, watchdog, DoH du navigateur et ACL de `.env`. |
| **Journalisation du pare-feu** | — | ✅ | ✅ | ✅ | Active la journalisation des paquets bloqués sur les profils Domaine/Privé/Public. |
| **Journalisation du client DNS** | — | ✅ | ✅ | ✅ | Active le canal `Microsoft-Windows-DNS-Client/Operational` pour les diagnostics. |
| **Defender en audit** | — | ✅ | ✅ | ✅ | ASR, Network Protection et Controlled Folder Access en mode **audit**, sans bloquer d'applications. |
| **App Control/WDAC** | — | ✅ | ✅ | ✅ | Vérifie la présence de stratégies `.cip` actives ; ne les modifie pas. |
| **BitLocker** | — | ✅ | ✅ | ✅ | Vérifie l'état du chiffrement ; n'active pas BitLocker et ne génère pas de clés. |
| **Hyper-V / Sandbox** | — | ✅ | ✅ | ✅ | Vérifie si les fonctionnalités sont disponibles ; ne les installe pas. |
| **AppLocker** | — | — | ✅ | ✅ | Vérifie le service et les stratégies ; ne bloque pas d'applications. |
| **Credential Guard** | — | — | ✅ | ✅ | Vérifie VBS/Credential Guard ; ne modifie pas le démarrage. |
| **Application Guard** | — | — | ✅ | ✅ | Vérifie si la fonctionnalité est installée ; ne l'active pas. |
| **Rapport Enterprise** | — | — | — | ✅ | Génère `edition-hardening.report.json` avec tous les états et l'audit. |

### Pourquoi Home n'embarque pas les modules de Pro

Ce n'est pas une limitation artificielle : Windows Home n'inclut pas l'éditeur de stratégie de groupe locale (`gpedit.msc`), AppLocker, Credential Guard, BitLocker complet, Hyper-V ni Windows Sandbox. Il ne prend pas non plus en charge les règles ASR de Defender avec la même couverture que Pro/Enterprise. Le cœur de la forteresse ne dépend d'aucun de ces éléments, donc Home fonctionne parfaitement avec le profil de base.

### Pourquoi Pro n'embarque pas AppLocker ni Credential Guard

Microsoft réserve AppLocker et Credential Guard à **Education et Enterprise**. Pro dispose bien d'App Control/WDAC, BitLocker, Hyper-V, Sandbox et des règles ASR/NP/CFA en audit ; c'est pourquoi son profil est « Avancé », et non « Enterprise ».

Controlled Folder Access existe également sous Home, mais le module d'audit est activé à partir de Pro afin de ne pas modifier le profil de base de Home. Il n'est activé en mode blocage sur aucune édition.

### Ce qui est réellement appliqué

- **Journalisation du pare-feu** : modifie `LogBlocked` et la taille maximale du journal. La valeur précédente est enregistrée pour `-Undo`.
- **Journalisation du client DNS** : active un canal d'événements. Le fait qu'il était actif ou non est enregistré pour `-Undo`.
- **Defender en audit** : si Defender est actif, ajoute des règles ASR en `AuditMode`, active Network Protection en mode audit (`2`) et Controlled Folder Access en mode audit (`2`). Il ne passe **rien** en mode blocage.
- **AppLocker, App Control/WDAC, Credential Guard, BitLocker, Hyper-V, Sandbox et Application Guard** : lecture seule. Leur état est signalé et n'est pas modifié.
- **Rapport Enterprise** : JSON contenant le profil, les modules appliqués, les modules ignorés, les relevés et les avertissements.

---

## 3. Ce qui change sur chaque édition

### Windows Home — Profil de base

- Cœur complet : DNS local, Tor, DoH, `.onion`, filtres, pare-feu, failsafe, watchdog, DoH du navigateur et ACL des identifiants.
- Aucun module d'audit Windows.
- C'est le profil recommandé pour les machines personnelles : moins de surface de modification et les mêmes garanties DNS.

### Windows Pro — Profil avancé

- Tout ce qui est dans Home.
- Journalisation du pare-feu et du client DNS pour diagnostiquer les blocages.
- Audit Defender (ASR/NP/CFA) sans blocage.
- Vérifications App Control/WDAC, BitLocker et Hyper-V/Sandbox.

### Windows Education — Profil Education

- Tout ce qui est dans Pro.
- Vérifications AppLocker, Credential Guard et Application Guard.
- Utile sur les machines éducatives qui disposent déjà de stratégies d'applications.

### Windows Enterprise — Profil Enterprise

- Tout ce qui est dans Education.
- Rapport consolidé `edition-hardening.report.json`.
- Affiche l'état de l'audit avancé et de chaque fonctionnalité.
- N'active pas AppLocker/WDAC/Credential Guard automatiquement : en entreprise, ces stratégies doivent être déployées via Intune/GPO et testées au préalable.

### Éditions spéciales

- **Pro for Workstations** : mêmes capacités que Pro pour la forteresse.
- **Pro Education** : traitée comme Pro ; AppLocker/Credential Guard ne sont pas garantis.
- **Enterprise LTSC / IoT Enterprise** : profil Enterprise ; certaines fonctionnalités facultatives (Application Guard, Store) peuvent ne pas être installées. Le rapport l'indique comme `not found`.
- **Windows Server** : détectée comme Enterprise, mais le projet est conçu pour Windows 10/11 de bureau. GoodbyeDPI et les modules de bureau ne sont pas garantis.

---

## 4. Comment c'est appliqué et annulé

L'installateur appelle automatiquement :

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

Pour voir ce qu'il ferait sans rien modifier :

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

Si vous préférez installer uniquement le cœur sans toucher au durcissement natif, utilisez `install_fortress.ps1 -SkipEditionHardening`. L'installateur simplifié ne le fait pas par défaut : sous Home il n'y a pas de modules supplémentaires et sous Pro/Enterprise ils sont appliqués en mode audit.

Pour annuler les modifications du pare-feu, du client DNS et de Defender :

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

L'état d'origine est enregistré dans :

```text
C:\AdGuardHome\edition-hardening.state.json
```

Le rapport lisible par machine est enregistré dans :

```text
C:\AdGuardHome\edition-hardening.report.json
```

`DESINSTALAR.cmd` exécute également `-Undo` automatiquement. Si une modification ne peut pas être annulée, il conserve le fichier d'état pour réessayer et avertit l'utilisateur.

---

## 5. Est-ce que tout fonctionne par Ethernet ?

**Oui.** Le cœur de la forteresse fonctionne de la même manière par câble Ethernet qu'en Wi-Fi. Aucune fonctionnalité ne dépend de l'adaptateur sans fil :

| Composant | Dépendance à Ethernet |
|---|---|
| AdGuard Home | Écoute sur `127.0.0.1:53` et `::1:53` ; ne dépend pas de l'interface physique. |
| Tor SOCKS5 | Écoute sur `127.0.0.1:9050` ; le trafic sort par la connexion active, qu'elle soit Ethernet ou Wi-Fi. |
| Tor DNSPort | Écoute sur `127.0.0.1:5350` ; résout `.onion` sans dépendre de l'interface. |
| Pare-feu antifuite | Bloque les ports sortants 53/UDP, 53/TCP, 853/TCP et 5353/UDP ; s'applique à toutes les interfaces. |
| Failsafe | Configure les adaptateurs physiques actifs, Ethernet inclus. |
| Watchdog | Inclut `Ethernet` dans la synchronisation d'IP locale si le service LAN est activé. |
| GoodbyeDPI | Fonctionne au niveau de WinDivert ; ne distingue pas Ethernet du Wi-Fi. |
| DoH du navigateur | C'est une stratégie du navigateur ; elle ne dépend pas du réseau. |

### Comment l'installateur configure Ethernet

1. Énumère les adaptateurs via `Get-NetAdapter` dont l'état est `Up`.
2. Exclut ceux qui semblent être virtuels/Hyper-V.
3. Définit `127.0.0.1` comme DNS IPv4 sur chaque adaptateur physique actif.
4. Vide le cache DNS.
5. Le failsafe vérifie toutes les deux minutes et rétablit `127.0.0.1` si le DHCP ou un VPN l'a modifié.

Vérification manuelle :

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

Si l'adaptateur Ethernet apparaît avec `127.0.0.1`, le DNS passe bien par la forteresse.

### Cas particuliers à connaître

1. **Seul un adaptateur virtuel est actif** (Hyper-V, VPN, Docker, WSL) : l'installateur exclut les adaptateurs virtuels. S'il n'y a aucun adaptateur physique `Up`, le DNS n'est pas configuré automatiquement. Branchez le câble ou configurez le DNS manuellement.
2. **Ethernet avec portail captif ou 802.1X** : le DNS peut être défini sur `127.0.0.1` avant votre authentification. Si le portail ne se charge pas, déconnectez-vous puis reconnectez-vous ; le failsafe rétablira la configuration. Vous pouvez aussi exécuter `COMPROBAR.cmd` pour voir l'état.
3. **IPv6** : l'installateur configure le DNS IPv4 (`127.0.0.1`). AdGuard écoute sur `::1`, mais Windows ne reçoit pas automatiquement `::1` comme DNS IPv6. Sur un réseau **IPv6 uniquement**, vous devez l'ajouter manuellement :
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
   Sur les réseaux double pile (dual-stack) normaux, IPv4 fonctionne et les règles de pare-feu bloquent le DNS IPv6 direct afin qu'il n'y ait aucune fuite.
4. **Routeur distribuant son propre DNS** : l'installateur modifie le DNS **de ce PC**, pas celui du routeur. Les autres appareils du réseau local continueront d'utiliser le DNS du routeur. Pour protéger tout le réseau local, le routeur doit pointer vers AdGuard Home ; cela sort du cadre de ce dépôt.
5. **Plusieurs cartes à la fois** (Ethernet + Wi-Fi) : le DNS est configuré sur toutes les cartes physiques actives. Il n'y a aucun conflit : elles pointent toutes vers le même AdGuard local.
6. **VPN tiers** : le failsafe agit sur les adaptateurs physiques ; les adaptateurs virtuels du VPN sont laissés de côté. Si le VPN modifie le DNS de l'adaptateur physique et qu'AdGuard répond, le failsafe le remet à `127.0.0.1` car les règles antifuite bloquent le DNS externe. Si vous voulez que le VPN utilise AdGuard, configurez également le DNS du VPN sur `127.0.0.1`.

---

## 6. Questions rapides

**La version Home perd-elle des fonctionnalités de confidentialité ?** Non. Elle perd les modules de durcissement natifs de Windows dont Home ne dispose pas (AppLocker, Credential Guard, BitLocker, Hyper-V, etc.), mais elle conserve l'ensemble du cœur DNS/Tor/pare-feu/failsafe/watchdog.

**Enterprise est-elle plus sûre pour la forteresse ?** Elle ajoute de l'audit et de la visibilité, pas davantage d'anonymat DNS. L'anonymat dépend de Tor et de la configuration d'AdGuard, qui sont identiques sur toutes les éditions.

**AppLocker est-il activé sous Enterprise ?** Pas automatiquement. Seul son état est vérifié. Activer AppLocker sans stratégie testée peut empêcher les programmes de s'ouvrir.

**Puis-je utiliser Ethernet et le Wi-Fi en même temps ?** Oui. Les deux adaptateurs physiques actifs pointent vers `127.0.0.1` ; le trafic DNS local atteint toujours AdGuard.

**Le watchdog modifie-t-il l'IP de `bind_hosts` si je change de réseau ?** Uniquement si vous avez ajouté une IP locale (LAN) à `bind_hosts` dans `AdGuardHome.yaml`. Par défaut, le modèle écoute uniquement sur le loopback et ne nécessite aucune synchronisation d'IP.

---

## Mise à jour v2.2.9

Cette traduction est basée sur la version 2.2.3 conservée dans la sauvegarde locale. Les nouveautés 2.2.4–2.2.9 (installateur vérifié SHA-256/Authenticode, notifications Snort fail-closed via Tor, failsafe DNS tolérant, 55 règles Snort et 12 langues) sont détaillées dans [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
