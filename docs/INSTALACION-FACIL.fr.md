# Installation facile (pour débutants)

[English](INSTALACION-FACIL.en.md) · [Español](INSTALACION-FACIL.md) · [Français](INSTALACION-FACIL.fr.md) · [Deutsch](INSTALACION-FACIL.de.md) · [Português](INSTALACION-FACIL.pt.md) · [Italiano](INSTALACION-FACIL.it.md) · [Polski](INSTALACION-FACIL.pl.md) · [Русский](INSTALACION-FACIL.ru.md) · [中文](INSTALACION-FACIL.zh.md) · [العربية](INSTALACION-FACIL.ar.md) · [Ελληνικά](INSTALACION-FACIL.el.md) · [Svenska](INSTALACION-FACIL.sv.md)

Ce guide s'adresse à toute personne n'ayant **jamais utilisé GitHub, PowerShell ou Tor**.
Vous n'avez pas besoin de savoir programmer : il suffit de télécharger, décompresser et double-cliquer.

> Téléchargez toujours les fichiers depuis ce dépôt officiel ou depuis les pages officielles
> d'AdGuard, de Tor et de GoodbyeDPI indiquées ci-dessous. N'utilisez pas de copies tierces.

> Si vous savez déjà administrer Windows, utilisez la section technique du
> [README](../README.fr.md). Ce guide fait la même chose, mais en expliquant chaque clic.

> **Windows Famille (Home), Pro, Éducation ou Entreprise :** vous n'avez rien à
> choisir. L'installateur détecte votre édition et applique le profil
> correspondant. L'édition Famille reste sur l'essentiel et Entreprise ajoute davantage de vérifications, mais le
> cœur DNS/Tor est identique. Cela fonctionne de la même manière en **Wi-Fi ou par câble Ethernet**.
> Détails dans [EDICIONES-WINDOWS.en.md](EDICIONES-WINDOWS.fr.md).

---

## Ce que vous allez installer

| Programme | À quoi il sert | Obligatoire ? |
|---|---|---|
| **AdGuard Home** | Filtre la publicité, les logiciels malveillants et la télémétrie pour toute la machine. C'est le cœur de la forteresse. | Oui |
| **Tor** | Fait passer les requêtes DNS par trois serveurs chiffrés, afin que votre FAI ne puisse pas voir quels domaines vous demandez. | Oui |
| **GoodbyeDPI** | Aide à empêcher votre FAI de bloquer des pages par inspection du trafic (DPI). | Recommandé |
| **Node.js portable** | Alimente la sentinelle qui détecte les domaines suspects et le générateur de trafic leurre. | Recommandé |

**Important :** cette forteresse protège les **requêtes DNS** (le « carnet d'adresses »
d'Internet), et non l'ensemble de votre navigation. Votre trafic web et vidéo normal ne passe pas
par Tor. Ce que vous obtenez, c'est que votre FAI ne peut pas voir quels domaines vous
résolvez, et que la publicité et les logiciels malveillants sont bloqués avant toute connexion.

---

## Avant de commencer

Vous avez besoin de :

- Un PC avec **Windows 10 ou 11, 64 bits**.
- Un compte Windows disposant des droits **administrateur**.
- Une **connexion Internet** (pour télécharger les programmes).
- Entre **20 et 40 minutes**.
- Votre mot de passe utilisateur Windows, au cas où Windows le demanderait lors de l'élévation
  des privilèges.

Ne l'installez pas sur un ordinateur professionnel contrôlé par votre entreprise : les stratégies
d'entreprise peuvent bloquer le changement de DNS. Il n'est pas non plus compatible avec le
**point d'accès sans fil mobile** de Windows (l'installateur désactive `SharedAccess`, le service qui
le gère). Le partage de connexion USB fonctionne en revanche.

---

## Résumé en 6 étapes

1. Téléchargez ce dépôt et décompressez-le dans `C:\fortaleza`.
2. Installez AdGuard Home et créez votre utilisateur dans son assistant.
3. Décompressez Tor dans `C:\Tor`.
4. Décompressez GoodbyeDPI dans `C:\GoodbyeDPI` (recommandé).
5. Double-cliquez sur `INSTALAR.cmd` et patientez.
6. Vérifiez que tout est au vert avec `COMPROBAR.cmd`.

---

## Étape 1 — Télécharger le dépôt (sans installer git)

1. Ouvrez cette adresse dans votre navigateur :
   <https://github.com/jpscalero/adguardhome-tor-dns-fortress>
2. Cliquez sur le bouton vert **`Code`** et choisissez **`Download ZIP`**.
3. Ouvrez votre dossier **Téléchargements**. Vous verrez un fichier appelé
   `adguardhome-tor-dns-fortress-main.zip`.
4. Faites un clic droit dessus et choisissez **Extraire tout…**. Sous Windows 11, cette option peut se trouver sous
   **Afficher plus d'options**.
5. Dans la fenêtre qui apparaît, supprimez le chemin affiché et saisissez exactement :

   ```text
   C:\fortaleza
   ```

6. Cliquez sur **Extraire**.
7. Ouvrez `C:\fortaleza` et vérifiez que `INSTALAR.cmd`, `COMPROBAR.cmd` et le
   dossier `scripts` s'y trouvent.

> Si à l'intérieur de `C:\fortaleza` vous voyez un autre dossier appelé
> `adguardhome-tor-dns-fortress-main`, ouvrez-le et déplacez **tout son contenu**
> d'un niveau vers le haut, afin que `C:\fortaleza\INSTALAR.cmd` existe. L'installateur a besoin
> de ce chemin exact.

Vous n'avez besoin ni d'un compte GitHub ni d'installer quoi que ce soit d'autre pour cette étape.

---

## Étape 2 — Installer AdGuard Home et créer votre utilisateur

AdGuard Home est le programme qui filtre le DNS. Nous l'installons en premier car son
assistant crée le mot de passe du panneau ; l'installateur de la forteresse le réutilise.

> Si vous préférez ne pas le télécharger manuellement, `INSTALAR.cmd` peut également télécharger ou
> mettre à jour `AdGuardHome.exe` (`v1.0.0`, vérifié par SHA-256) automatiquement dans
> `C:\AdGuardHome` et vous inviter à lancer l'assistant.

1. Ouvrez <https://github.com/AdguardTeam/AdGuardHome/releases/latest>.
2. Dans la section **Assets**, téléchargez le fichier
   **`AdGuardHome_windows_amd64.zip`** (la version 64 bits).
3. Ouvrez le dossier Téléchargements, faites un clic droit sur le ZIP et choisissez **Extraire tout…**.
4. Saisissez ceci comme destination :

   ```text
   C:\AdGuardHome
   ```

5. Cliquez sur **Extraire**. Vérifiez que `C:\AdGuardHome\AdGuardHome.exe` existe.
6. Faites un **clic droit** sur `AdGuardHome.exe` et choisissez
   **Exécuter en tant qu'administrateur**.
7. Si l'avertissement bleu **« Windows a protégé votre ordinateur »** apparaît, cliquez sur
   **Informations complémentaires → Exécuter quand même**. C'est normal pour les programmes téléchargés depuis GitHub
   sans signature commerciale.
8. Une fenêtre noire s'ouvrira puis, après quelques secondes, votre navigateur sur
   `http://127.0.0.1:3000`. S'il ne s'ouvre pas tout seul, saisissez cette adresse dans le
   navigateur.
9. Terminez l'assistant :
   - Créez un **utilisateur** (par exemple `admin`).
   - Créez un **mot de passe** et **notez-le**. Vous en aurez besoin deux fois de plus.
   - Laissez les options proposées par défaut.
   - S'il vous interroge sur le port DNS et indique que le port 53 est occupé, choisissez **5353** et
     continuez. L'installateur le corrigera plus tard.
10. Une fois terminé, vous verrez le panneau AdGuard Home. **Fermez la fenêtre noire**
    (celle du programme, pas celle du navigateur) avec `Ctrl+C` ou avec la croix `X`. S'il vous demande
    s'il faut arrêter le traitement par lots, répondez oui.
11. Vérifiez que le fichier `C:\AdGuardHome\AdGuardHome.yaml` a bien été créé. S'il
    n'existe pas, recommencez l'assistant.

> **N'installez pas encore AdGuard Home en tant que service.** `INSTALAR.cmd` s'en
> charge à la fin, une fois la configuration prête.

---

## Étape 3 — Décompresser Tor dans `C:\Tor`

1. Ouvrez <https://www.torproject.org/download/tor/>.
2. Dans la section **Expert Bundle**, téléchargez la version **Windows**. Ne
   téléchargez pas Tor Browser : pour ce guide, vous avez besoin de l'*Expert Bundle*, qui
   inclut `tor.exe`.
3. Décompressez le fichier ZIP.
4. Créez le dossier `C:\Tor` et déplacez-y le contenu, afin que ceci existe
   exactement :

   ```text
   C:\Tor\tor.exe
   ```

   Si le ZIP crée un sous-dossier avec un nom long, entrez dedans et déplacez
   **tout** vers `C:\Tor`.

Il n'est pas nécessaire d'exécuter `tor.exe` manuellement : l'installateur l'enregistre comme
service et le démarre.

---

## Étape 4 — GoodbyeDPI (recommandé, non obligatoire)

GoodbyeDPI empêche certains opérateurs de bloquer des pages par DPI. Si votre connexion
fonctionne bien et que vous ne subissez pas de censure, vous pouvez sauter cette étape ; le DNS et Tor
fonctionneront de la même manière, mais la vérification finale affichera un `FAILED` sur le point 7. C'est
attendu et cela n'affecte pas la confidentialité DNS.

1. Ouvrez <https://github.com/ValdikSS/GoodbyeDPI/releases/latest>.
2. Téléchargez le fichier `.zip` de la release (pas le code source).
3. Décompressez le contenu dans :

   ```text
   C:\GoodbyeDPI
   ```

4. Vérifiez que `goodbyedpi.exe` et un fichier appelé `service_install....cmd` se trouvent
   à l'intérieur.
5. Certains antivirus signalent GoodbyeDPI ou son pilote `WinDivert` comme
   suspects. C'est un faux positif connu en raison du type de technique utilisé. Si
   votre antivirus le bloque, vous pouvez sauter cette étape.
6. Si vous jouez à des jeux avec anti-triche (Valorant/Vanguard, Easy Anti-Cheat,
   BattlEye), GoodbyeDPI peut interférer. Dans ce cas, ignorez cette étape : le DNS et Tor continuent
   de vous protéger.

---

## Étape 5 — Exécuter l'installateur

1. Ouvrez `C:\fortaleza`.
2. **Double-cliquez** sur **`INSTALAR.cmd`**.
3. Si Windows affiche **« Windows a protégé votre ordinateur »**, cliquez sur
   **Informations complémentaires → Exécuter quand même**. Ensuite, l'avertissement du **Contrôle de compte d'utilisateur**
   apparaîtra : cliquez sur **Oui**. Si l'avertissement n'apparaît pas, faites un clic droit sur
   `INSTALAR.cmd` et choisissez **Exécuter en tant qu'administrateur**.
4. Une fenêtre bleue s'ouvrira. Vous verrez quelque chose comme :

   ```text
   [1/5] Preparing the panel user and password...
   [*] Reading the user created by AdGuard Home...
   Enter the panel password for 'admin':
   ```

5. Saisissez **le même mot de passe que celui créé dans l'assistant AdGuard Home** et appuyez sur
   `Entrée`. Il vous le demandera deux fois pour éviter les fautes de frappe. Rien ne s'affichera à l'écran pendant que
   vous tapez : c'est normal, c'est ainsi que les mots de passe sont protégés. Si `config\.env`
   existait déjà, il ne le redemandera pas.
6. L'installateur fera le reste tout seul :
   - télécharge ou met à jour AdGuard Home (`v1.0.0`, vérifié par SHA-256) s'il est absent ou obsolète ;
   - copie votre utilisateur dans la configuration durcie ;
   - crée `config\.env` avec vos identifiants ;
   - télécharge Node portable s'il est absent ;
   - neutralise le détournement du port 53 ;
   - définit le DNS de la machine sur `127.0.0.1` ;
   - crée les règles de pare-feu anti-fuite ;
   - enregistre le watchdog, le failsafe, l'analyseur et la rotation vérifiée (opt-in) ;
   - garantit `ControlPort 9051` dans Tor pour les diagnostics de ponts (bridges) ;
   - ajoute les clés opt-in 2.1.0 manquantes à `config\.env` sans toucher à vos identifiants ;
   - installe et démarre les services AdGuard Home et Tor ;
   - exécute la vérification finale (28 points).

7. Lorsqu'il a terminé, le panneau AdGuard Home s'ouvre dans le navigateur. Connectez-vous avec
   l'utilisateur et le mot de passe que vous avez créés.

La première fois, cela peut prendre plusieurs minutes car AdGuard télécharge les
listes de blocage via Tor. Il est normal que la vérification finale prenne un moment ou qu'un
élément apparaisse en jaune/rouge : attendez deux minutes et exécutez `COMPROBAR.cmd`.

### Ce que signifie chaque résultat

- **`OK` en vert** : cet élément fonctionne.
- **`WARNING` en jaune** : un module optionnel n'est pas actif (par exemple, la
  sentinelle si vous n'avez pas installé Node). Le DNS reste protégé.
- **`FAILED` en rouge** : cet élément ne fonctionne pas. Consultez la section
  [Si quelque chose échoue](#si-quelque-chose-échoue).

---

## Étape 6 — Vérifier quand vous le souhaitez

1. Ouvrez `C:\fortaleza`.
2. Double-cliquez sur **`COMPROBAR.cmd`**.
3. Acceptez l'avertissement administrateur.
4. À la fin, vous verrez un résumé :

   ```text
   ✅ ALL TESTS PASSED (27/27): FORTRESS 100% ACTIVE
   ```

   ou

   ```text
   ✅ CRITICAL CORE PROTECTED (25/27 services OK, 2 warnings...)
   ```

La deuxième phrase n'est pas une erreur : elle signifie que le DNS et Tor fonctionnent et qu'il ne manque qu'un
module optionnel.

### Vérifications manuelles rapides

Ouvrez le panneau sur <http://127.0.0.1:3000>. Sous **Filtres**, les listes actives
doivent apparaître. Sous **Paramètres → DNS**, le mode doit être `parallel` et les
serveurs amont (upstreams) doivent commencer par `https://`.

Si vous voulez voir le blocage en action, ouvrez une console et exécutez :

```powershell
nslookup doubleclick.net 127.0.0.1
```

La réponse doit être `0.0.0.0` ou une erreur de domaine inexistant. Si une adresse
IP publique est renvoyée, les listes ne sont pas encore chargées ou AdGuard n'utilise pas la bonne
configuration.

---

## Si quelque chose échoue

### « Windows a protégé votre ordinateur » ou « Windows a bloqué cette application »

Cliquez sur **Informations complémentaires → Exécuter quand même**. Cela arrive parce que les fichiers sont téléchargés
depuis GitHub et ne portent pas de signature commerciale payante.

### « Impossible de charger le fichier … car l'exécution de scripts est désactivée »

N'exécutez pas les fichiers `.ps1` en double-cliquant dessus. Utilisez toujours `INSTALAR.cmd`,
`COMPROBAR.cmd` ou `DESINSTALAR.cmd` : ils gèrent la stratégie d'exécution sans
modifier la configuration du système.

### L'installateur indique que `C:\AdGuardHome\AdGuardHome.yaml` est manquant

Vous n'avez pas encore terminé l'assistant d'AdGuard Home. Revenez à
[l'étape 2](#étape-2-installer-adguard-home-et-créer-votre-utilisateur), créez l'utilisateur et
fermez la fenêtre noire. Ensuite, exécutez de nouveau `INSTALAR.cmd`.

### « Le port 53 est utilisé » ou AdGuard ne démarre pas

Le service `SharedAccess` (ICS) de Windows réserve le port 53. `INSTALAR.cmd` le désactive, mais si
quelque chose le réactive (une mise à jour, le point d'accès mobile), exécutez de nouveau `INSTALAR.cmd`.
Il est sans danger de le relancer.

### Je n'ai plus d'Internet après l'installation

1. Attendez 30 secondes : les services sont peut-être en cours de démarrage.
2. Exécutez `COMPROBAR.cmd` et vérifiez si AdGuard Home et Tor sont au vert.
3. Si cela ne fonctionne toujours pas, ouvrez `C:\fortaleza` et exécutez cette commande dans une
   console PowerShell **en tant qu'administrateur** :

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\failsafe-dns.ps1 -Restore
   ```

   Cela remet le DNS en mode automatique et désactive les règles anti-fuite. C'est le
   filet de sécurité : cela ne supprime rien.

### Le panneau ne s'ouvre pas sur `http://127.0.0.1:3000`

Ouvrez une console PowerShell **en tant qu'administrateur** et vérifiez le service :

```powershell
Get-Service AdGuardHome
Start-Service AdGuardHome
```

Si le service n'existe pas, exécutez de nouveau `INSTALAR.cmd`.

### La sentinelle affiche un WARNING et le panneau fonctionne

Très probablement, le mot de passe enregistré dans `config\.env` ne correspond pas à celui du panneau. Ouvrez
`C:\AdGuardHome\config\.env` avec le **Bloc-notes**, corrigez la ligne
`ADGUARD_PASSWORD=` et enregistrez. Redémarrez ensuite la machine afin que le watchdog lance la
sentinelle avec le bon mot de passe.

### GoodbyeDPI ne s'installe pas ou l'antivirus le bloque

Il est optionnel. Vous pouvez l'ignorer : le DNS et Tor continueront de fonctionner. Si la vérification marque
le point 7 en rouge, c'est normal.

### Le point d'accès mobile Windows ne fonctionne plus

C'est une conséquence connue de la désactivation de `SharedAccess`. Le partage de connexion USB fonctionne en revanche. Si
vous avez besoin du point d'accès mobile, exécutez `DESINSTALAR.cmd` et réactivez le service avec :

```powershell
Set-Service SharedAccess -StartupType Manual
Start-Service SharedAccess
```

### Je veux revenir en arrière

1. Ouvrez `C:\fortaleza`.
2. Double-cliquez sur **`DESINSTALAR.cmd`**.
3. Acceptez l'avertissement administrateur et confirmez.

Cela annule les tâches planifiées, les règles de pare-feu, le DNS et les stratégies de navigateur. Cela ne
**désinstalle pas** AdGuard Home, Tor ou GoodbyeDPI, et conserve vos données et journaux.
Si vous souhaitez également supprimer ces éléments, exécutez depuis PowerShell **en tant qu'administrateur** :

```powershell
powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\uninstall_fortress.ps1 -RemoveData
```

---

## Questions fréquentes

### Cela fait-il passer toute ma navigation par Tor ?

Non. Tor est utilisé pour les requêtes DNS et pour qu'AdGuard télécharge ses listes de blocage. Votre
navigateur continue de se connecter directement aux sites web. Pour naviguer via Tor, vous avez besoin de Tor
Browser, qui est un autre programme.

### Pourquoi la première page met-elle un peu plus de temps à s'afficher ?

Chaque requête qui n'est pas en cache traverse trois nœuds Tor (entre 200 et 800 ms).
Ensuite, le cache d'AdGuard répond en 0 ms pour les domaines fréquents.

### Puis-je utiliser mon téléphone ou ma smart TV avec cette protection ?

Oui, mais ce guide ne configure que la machine sur laquelle il est installé. Pour
l'ensemble du réseau, vous devez exposer le DNS sur l'IP locale et modifier le DHCP du routeur ;
c'est une étape avancée qui sort du cadre de ce guide.

### Qu'est-ce que `config\.env` et pourquoi ne dois-je pas le partager ?

C'est le fichier où sont stockés le mot de passe du panneau et, si vous la configurez, la
clé Gemini. Quiconque le lit peut contrôler votre DNS. L'installateur supprime les
autorisations génériques, mais ne le téléversez pas sur GitHub et ne le collez pas dans une conversation.

### Quel mode d'IA est installé ?

Lors d'une nouvelle installation, l'installateur facile utilise `AI_MODE=off` : la sentinelle applique uniquement
des règles locales et **n'envoie aucun domaine sur Internet**. Si vous aviez déjà un
`config\.env`, votre mode est conservé. Si vous souhaitez une analyse par IA, modifiez
`C:\AdGuardHome\config\.env` et choisissez `aggregate` (seul un hachage salé est envoyé) ou
`full` (le domaine complet est envoyé, pour le débogage uniquement). Redémarrez ensuite la machine : le
watchdog démarre la sentinelle de lui-même au démarrage de Windows.

### Puis-je mettre à jour le dépôt sans perdre la configuration ?

Oui. Téléchargez le nouveau ZIP, décompressez-le dans un autre dossier et ne copiez que les
fichiers du dépôt que vous souhaitez mettre à jour (`scripts`, `launchers`, `docs`). Ne copiez pas
par-dessus `C:\AdGuardHome\AdGuardHome.yaml` ni `C:\AdGuardHome\config\.env` : vos données
et identifiants s'y trouvent. Exécutez ensuite de nouveau `INSTALAR.cmd` ; il conserve ce qui existe
déjà.

---

## Fichiers créés par l'installateur

| Chemin | Ce que c'est |
|---|---|
| `C:\AdGuardHome\AdGuardHome.yaml` | Configuration durcie d'AdGuard Home. |
| `C:\AdGuardHome\config\.env` | Identifiants du panneau et mode de la sentinelle. |
| `C:\AdGuardHome\AdGuardHome.yaml.bak-...` | Sauvegarde de votre configuration précédente. |
| `C:\AdGuardHome\watchdog.heartbeat` | Signe de vie du watchdog. |
| `C:\AdGuardHome\failsafe.log` | Journal du filet de sécurité DNS. |
| `C:\AdGuardHome\logs\` | Journaux de la sentinelle et du trafic leurre. |

Ne supprimez pas `config\.env` ni `AdGuardHome.yaml` si vous souhaitez conserver
l'installation.

---

## Couche optionnelle : Snort 2.9.x IDS sous Windows 11

Si vous souhaitez également une détection passive des intrusions réseau (scans Nmap, SSH, RDP, fuites DNS/DoT, WPAD, mDNS/LLMNR) avec des alertes `ntfy` routées via Tor :

1. Installez **Npcap** (avec *Loopback Support*) et **Snort 2.9.x Win64** dans `C:\Snort`.
2. Exécutez en tant qu'administrateur :

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Vérifiez le tout en un clic via **`COMPROBAR_SNORT.cmd`**. Pour supprimer uniquement Snort sans toucher à AdGuard/Tor/GoodbyeDPI, exécutez `revert_snort.ps1` (voir [SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.fr.md)).

---

## Mise à jour v2.2.9

Cette traduction est basée sur la version 2.2.3 conservée dans la sauvegarde locale. Les nouveautés 2.2.4–2.2.9 (installateur vérifié SHA-256/Authenticode, notifications Snort fail-closed via Tor, failsafe DNS tolérant, 55 règles Snort et 12 langues) sont détaillées dans [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
