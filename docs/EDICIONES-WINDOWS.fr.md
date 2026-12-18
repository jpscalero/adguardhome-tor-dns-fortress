# Compatibilité d'édition Windows et Ethernet

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

Ce document explique quels modules de forteresse sont activés dans * * Windows Home,
Pro, éducation et entreprise
L'ordinateur est connecté par câble **Ethernet** au lieu du WiFi.

> **Sommaire:** le noyau de chien DNS / Tor / pare-feu / panne / montre est identique du tout
> éditions. Ce qui change est le dashing natif de Windows qui peut être
> ajouter ci-dessus. La maison reste dans le profil de base Pro, Education et Entreprise
> ajouter des modules d'audit et de vérification, jamais automatique
> demandes.

---

## 1. Comment détecter un problème

L'installateur lit le problème réel du registre Windows et calcule un profil:

```powershell
# Ver el perfil sin cambiar nada
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

La détection utilise:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`, `DisplayVersion`, `CurrentBuildNumber` et `UBR`
- `[Environment]::Is64BitOperatingSystem`

Publications signalées:

| Édition Windows | Édition régulière | Profil | Niveau |
|---|---|---|---|
| Accueil / Core / Langue unique | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | Sommaire | 1 |
| Pour | `Professional`, `ProfessionalN` | Pour | 2 |
| Pro pour les postes de travail | `ProfessionalWorkstation` | Pour | 2 |
| Éducation pro | `ProfessionalEducation` | Pour | 2 |
| Éducation | `Education`, `EducationN` | Éducation | 3 |
| Entreprise | `Enterprise`, `EnterpriseN` | Entreprise | 4 |
| Entreprise LTSC | `EnterpriseS`, `EnterpriseSN` | Entreprise | 4 |
| IdO Entreprise | `IoTEnterprise`, `IoTEnterpriseS` | Entreprise | 4 |
| Serveur Windows | `ServerStandard`, `ServerDatacenter`, etc. | Entreprise | 4 (non officiellement soutenu) |
| Édition inconnue | — | Accueil (minimum) | 1 |

`Windows 10` et `Windows 11` se distinguent par une construction (`22000` ou plus)
Windows 11). La version (`22H2`, `23H2`, `24H2`, `26H2`...) est affichée mais ne le fait pas
modifier le profil: Ce qu'il commande est l'édition réelle et les capacités du système.

### Construire un profil

Un profil en béton peut être demandé pour tester ou pour une installation contrôlée:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

Forzar **n'invente pas de capacités**: si une maison Windows est forcée à Enterprise,
les modules que Home ne supporte pas sont toujours omis. Le profil forcé décide seulement
ce que les modules disponibles sont destinés.

De plus, un profil **demandé n'excède jamais le problème réel de**: `Tier` efficace
les coupes au niveau et au profil détectés apparaissent sous le nom d'Enterprise
limité à avancé) C'est comme ça que chaque ordinateur bloque ses profils.
ont été remplacés par le texte suivant:

| Édition actuelle | Profils que vous pouvez exécuter | Profilés coupés |
|---|---|---|
| Sommaire | Accueil (Basique) | Pro, éducation et entreprise |
| Pour | Accueil et Pro (jusqu'à avancé) | Éducation et entreprises |
| Éducation | Accueil, pro et éducation (jusqu'à l'éducation) | Entreprise |
| Entreprise | Tous (jusqu'à la Société) | — |

Pour vérifier sans rien changer:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

Sur un ordinateur Home, Pro ou Education la sortie affichera 'EntrepriseRapport: Numéro
disponible dans ce numéro de Windows ` y ` Tier 'coup en haut de
profil.

---

## 2. Matrice de modules

Légende: ✅ est appliqué ou vérifié; - Ça a été omis.

| Module | Sommaire | Pour | Éducation | Entreprise | Que fait-elle? |
|---|:---:|:---:|:---:|:---:|---|
| **DNS / Tor** | ✅ | ✅ | ✅ | ✅ | AdGuard Home, Tor SOCKS5, DoH, DNSPort `.onion`, filtres, cache, pare-feu anti-évasion, Failsafe, chien de montre, navigateur DoH et ACL `.env`. |
| **Fiche pare-feu** | — | ✅ | ✅ | ✅ | Il active l'enregistrement des paquets bloqués dans les profils Domain / Private / Public. |
| **enregistrement client DNS** | — | ✅ | ✅ | ✅ | Il active le canal `Microsoft-Windows-DNS-Client/Operational` pour le diagnostic. |
| **Défendre dans** Audit | — | ✅ | ✅ | ✅ | ASR, Protection réseau et accès contrôlé au dossier en mode audit ****, sans bloquer les applications. |
| Contrôle de l'application **/ WDAC** | — | ✅ | ✅ | ✅ | Vérifiez les politiques actives de `.cip` Ne les modifiez pas. |
| **BitLocker** | — | ✅ | ✅ | ✅ | Vérifiez que l'état du chiffre n'active pas BitLocker ou ne génère pas de clés. |
| **Hyper-V / Sandbox** | — | ✅ | ✅ | ✅ | Vérifiez si les caractéristiques sont disponibles Ne les mettez pas en place. |
| **AppLocker** | — | — | ✅ | ✅ | Vérifier le service et les politiques ne bloque pas les applications. |
| **Protection créative** | — | — | ✅ | ✅ | VBS / Crète Guard vérifier Il ne change pas son départ. |
| **Application Guard** | — | — | ✅ | ✅ | Vérifiez si la fonctionnalité est installée Ne l'allumez pas. |
| **Rapport sur les entreprises** | — | — | — | ✅ | Génére `edition-hardening.report.json` avec tous les états et audit. |

### Pourquoi Home ne porte pas les modules de Pro

Ce n'est pas une limitation artificielle. Windows Home n'inclut pas l'éditeur de directive
local (`gpedit.msc`), AppLocker, Creative Guard, BitLocker complet, Hyper-V
Ou Windows Sandbox. Elle n'accepte pas non plus les règles de défense de l'ASR avec les mêmes
couvrir ce Pro / Enterprise. Le noyau de la forteresse ne dépend de rien de tout
Cela, donc Home fonctionne parfaitement avec le profil de base.

### Pourquoi Pro n'a pas d'AppLocker et une Garde Crétale

Microsoft Reserve AppLocker et Creative Guard pour **Éducation et Entreprise**.
Pro a des règles de contrôle de l'application / WDCA, BitLocker, Hyper-V, Sandbox et ASR / NP / FCA
C'est pourquoi son profil est « avancé », pas « entreprise ».

L'accès au dossier contrôlé existe également à la maison, mais le module de vérification
activé de Pro pour éviter de changer le profil de base de Home. Pas activé
bloquant le mode sans problème.

### Ce qui s'applique vraiment

- **Registre des pare-feu**: changements `LogBlocked` et taille maximale du log. Être
enregistrer la valeur ci-dessus pour `-Undo`.
- Enregistrement **DNS Client**: active un canal événementiel. Il garde sa place s'il était
pour `-Undo`.
- **Défendre dans la vérification**: Si Defender est actif, ajoutez des règles ASR à
`AuditMode`, protection réseau activée en mode audit (`2`) et contrôlée
Accès au dossier en mode audit (`2`). **Aucun** ne met rien en bloc.
- * * AppLocker, contrôle d'application / WDCA, Protection créative, BitLocker, Hyper-V, Sandbox et
Protection des demandes * *: Je lis juste. Il a été signalé et son statut est inchangé.
- **Rapport sur les entreprises**: JSON avec profil, modules appliqués, modules
et les avertissements.

---

## 3. Ce qui change à chaque problème

### Maison Windows - Profil de base

- Noyau complet: DNS local, Tor, DoH, `.onion`, filtres, pare-feu, défaillance,
regarder chien, navigateur DoH et les identifiants ACL.
- Pas de modules d'audit Windows.
- C'est le meilleur profil pour l'équipement domestique: moins de zone de changement et
les mêmes garanties DNS.

### Windows Pro - Profil avancé

- Tout le truc de la maison.
- Enregistrement des clients Firewall et DNS pour diagnostiquer les blocs.
- Vérification de la défense non verrouillée (ASR / NP / FCA).
- Contrôle App / WDAC, BitLocker et Hyper-V / Sandbox vérifications.

### Windows Education - Profil de l'éducation

- Tout ce truc de Pro.
- Vérifications d'AppLocker, Creative Guard et Application Guard.
- Utile dans les équipes éducatives où des politiques d'application existent déjà.

### Windows Enterprise - Profil d'entreprise

- Toute l'histoire de l'éducation.
- Rapport de synthèse `edition-hardening.report.json`.
- Il montre l'état d'avancement de la vérification et toutes les capacités.
- Ne pas activer automatiquement AppLocker / WDCA / Creative Guard: avec une entreprise qui
les politiques doivent être déployées avec Intune / GPO et testées plus tôt.

### Éditions spéciales

- **Pro pour les postes de travail**: les mêmes compétences que Pro pour la forteresse.
- **Pro Education**: Il est traité comme Pro. AppLocker / Creative Guard sont manquants
garantie.
- **Entreprise LTSC / IoT Entreprise**: Profil de l'entreprise
En option (Application Guard, Store) ne peut pas être installé. Le rapport
Des réformes comme `no encontrado`.
- **Serveur Windows**: a été détecté comme Enterprise mais le projet a été pensé
pour Windows 10 / 11 bureau. GoodbyeDPI et ses modules ne sont pas garantis
Bureau.

---

## 4. Comment il est appliqué et inversé

L'installateur appelle automatiquement:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

Pour voir ce que je ferais sans rien changer:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

Si vous préférez installer seulement le noyau et ne pas toucher le durcissement natif, utilisez
`install_fortress.ps1 -SkipEditionHardening`. L'installateur facile ne se fait pas par
défaut: Chez Home il n'y a pas de modules supplémentaires et chez Pro / Enterprise ils sont appliqués à
Vérification.

Pour inverser les défis du pare-feu, DNS Client et Defender:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

L'état original est enregistré à:

```text
C:\AdGuardHome\edition-hardening.state.json
```

Le rapport lisible par machine est enregistré à:

```text
C:\AdGuardHome\edition-hardening.report.json
```

`DESINSTALAR.cmd` exécute également le `-Undo` automatiquement. Si quelque chose ne change pas
Il peut être inversé, conserve le fichier d'état pour réessayer et avertit.

---

## 5. Tout fonctionne pour Ethernet?

**Oui.** Le noyau de forteresse fonctionne aussi bien avec le câble Ethernet qu'avec
WiFi. Aucune fonction dépendant de l'adaptateur sans fil:

| Composante | Unité Ethernet |
|---|---|
| AdGuard Home | Écouter à `127.0.0.1:53` et `::1:53` Cela ne dépend pas de l'interface physique. |
| Tor SOCKS5 | Écouter le trafic `127.0.0.1:9050` passe par une connexion active, que ce soit Ethernet ou WiFi. |
| Tor DNSPort | Écouter à `127.0.0.1:5350` Solves `.onion` sans dépendre de l'interface. |
| Pare-feu anti-évasion | Il bloque les ports sortants 53 / UDP, 53 / TCP, 853 / TCP et 5353 / UDP. application à toutes les interfaces. |
| Échec | Configurez des adaptateurs physiques actifs incluant Ethernet. |
| chien de garde | Inclure `Ethernet` dans la synchronisation IP locale si le service LAN est activé. |
| GoodbyeDPI | Il fonctionne au niveau WinDivert. ne distingue pas Ethernet du WiFi. |
| Navigateur DoH | C'est une directive du navigateur. Ça ne dépend pas du réseau. |

### Comment configurer l'installateur Ethernet

1. Nommé avec `Get-NetAdapter` avec le statut `Up`.
2. Exclut ceux qui semblent virtuels / Hyper-V.
3. Il place `127.0.0.1` comme IPv4 DNS dans chaque adaptateur physique actif.
4. Purger le cache DNS.
5. Failsafe vérifie toutes les deux minutes et remet `127.0.0.1` si DHCP ou
Un VPN a été transformé.

Contrôle manuel:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

Si l'adaptateur Ethernet apparaît avec `127.0.0.1`, le DNS passe
force.

### Cas particuliers que vous devez connaître

1. **Il n'y a qu'un seul adaptateur virtuel activé** (Hyper-V, VPN, Docker, WSL): et
installateur exclut les virtuels. S'il n'y a pas d'adaptateur physique `Up`, nous ne
Configuration DNS automatiquement. Connectez le câble ou configurez le DNS à la main.
2. **Ethernet avec portail captif ou 802.1X**: DNS peut rester avec `127.0.0.1`
avant que je vous authentifie. Si le portail ne se charge pas, déconnecter et se reconnecter
Failsecure restaurera la configuration. Vous pouvez aussi courir
`COMPROBAR.cmd` pour le statut.
3. **IPv6**: L'installateur met en place DNS IPv4 (`127.0.0.1`). AdGuard écoute à
`::1` mais Windows ne reçoit pas `::1` comme DNS IPv6 automatiquement. Un réseau
**IPv6 -seulement** doit être ajouté à la main:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
Sur les réseaux dual-stop réguliers, IPv4 fonctionne et bloque les règles pare-feu
DNS IPv6 directement pour qu'il n'y ait pas de fuite.
4. Routeur **avec son propre DNS**: L'installateur modifie le DNS * * de ceci
PC * *, pas celui du routeur. D'autres périphériques LAN continueront d'utiliser DNS
Le routeur. Pour protéger l'ensemble du réseau local, le routeur doit cibler AdGuard Home.
C'est en dehors de ce dépôt.
5. **Plusieurs cartes à la fois** (Ethernet + WiFi): DNS sont mis en place
Des physiciens actifs. Pas de conflit: Ils pointent tous vers le même AdGuard local.
6. **VPN de tiers**: L'échec agit sur les adaptateurs physiques. et
Les adaptateurs VPN virtuels sont éteints. Si VPN change DNS de
adaptateur physique et AdGuard répond, Failsafe retourne à `127.0.0.1`
Parce que les règles anti-évasion bloquent le DNS externe. Si vous voulez utiliser VPN
AdGuard met également en place le VPN DNS à `127.0.0.1`.

---

## 6. Questions rapides

**Home perd des fonctions de confidentialité?** No. Perdre des modules de durcissement natifs
Windows que la maison n'a pas (AppLocker, Creative Guard, BitLocker, Hyper-V,
) mais conserve tout le noyau DNS / Tor / pare-feu / panne / chien de garde.

**Entreprise est-elle plus sûre pour le fort?** Ajouter audit et visibilité,
Plus d'anonymat DNS. L'anonymat dépend de Tor et de la configuration de
AdGuard, c'est pareil dans tous les numéros.

**AppLocker est-il activé chez Enterprise?** Non automatiquement. Vérifie sa
État. Activer AppLocker sans une politique éprouvée peut les empêcher d'ouvrir des programmes.

**Puis-je utiliser Ethernet et WiFi à la fois?** Oui. Les deux adaptateurs physiques actifs
pointe à `127.0.0.1` le trafic local DNS arrive toujours à AdGuard.

**Do Watchdog changer l'IP de `bind_hosts` si le réseau change?** Seulement si ajouté
un réseau local IP vers `bind_hosts` à `AdGuardHome.yaml`. Par défaut, le modèle écoute
uniquement au loopback et ne nécessite pas de synchronisation IP.
