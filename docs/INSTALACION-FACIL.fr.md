# 🟢 Installation Ultra-Simple (Pour Débutants — 3 Clics)

[English](INSTALACION-FACIL.en.md) · [Español](INSTALACION-FACIL.md) · [Français](INSTALACION-FACIL.fr.md) · [Deutsch](INSTALACION-FACIL.de.md) · [Português](INSTALACION-FACIL.pt.md) · [Italiano](INSTALACION-FACIL.it.md) · [Polski](INSTALACION-FACIL.pl.md) · [Русский](INSTALACION-FACIL.ru.md) · [中文](INSTALACION-FACIL.zh.md) · [العربية](INSTALACION-FACIL.ar.md) · [Ελληνικά](INSTALACION-FACIL.el.md) · [Svenska](INSTALACION-FACIL.sv.md)

Ce guide est conçu pour les personnes qui **n'ont jamais utilisé GitHub, PowerShell ni Tor**.
Vous n'avez besoin de saisir aucune commande ni de savoir programmer : il suffit de **télécharger, extraire et double-cliquer**.

> [!TIP]
> **Résumé ultra-rapide en 3 clics (v3.0.0) :**
> 1. Téléchargez `fortress-v3.0.0.zip` depuis [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (ou cliquez sur le bouton vert **`Code` → `Download ZIP`**).
> 2. Clic droit sur le fichier ZIP → **`Extraire tout...`** → **`Extraire`**.
> 3. Ouvrez le dossier et **double-cliquez sur `INSTALAR-TODO.cmd`** → cliquez sur **`Oui`** dans l'invite Windows et attendez la fin de l'opération.
>
> **Comment vérifier ?** Double-cliquez sur `COMPROBAR.cmd` (`29/29 OK` doit s'afficher).  
> **Comment tout supprimer si cela ne vous convient pas ?** Double-cliquez sur `DESINSTALAR.cmd` et Windows revient exactement à son état initial.

> **Foire aux questions rapide pour débutants :**
> - **Cela va-t-il ralentir Internet, YouTube ou mes jeux ?** Non. Votre navigation et vos vidéos ne passent PAS par Tor ; seules les requêtes DNS y transitent (et sont en plus mises en cache en RAM à **0 ms**).
> - **Est-il normal que Windows affiche un avertissement bleu « Windows a protégé votre ordinateur » ?** Oui, cela arrive pour tout projet gratuit sur GitHub sans signature commerciale payante. Cliquez sur **Informations complémentaires → Exécuter quand même**. Tous les programmes téléchargés sont vérifiés automatiquement par empreinte cryptographique **SHA-256**.
> - **Dois-je installer Snort ou l'IA avancée Fortress XDR ?** Non, ils sont **100 % facultatifs**. À la fin, l'installateur demande si vous voulez Snort ; appuyez sur `N` si vous souhaitez uniquement la protection DNS de base.

> Téléchargez toujours les fichiers de ce dépôt officiel ou de
> pages officielles d'AdGuard, Tor et GoodbyeDPI énumérées ci-dessous. Ne pas utiliser
> copies de tiers.

> Si vous savez déjà comment gérer Windows, utilisez la section technique de
> [Readme](../README.fr.md). Ce guide fait la même chose mais explique chaque clic.

> **Windows Accueil, Pro, Éducation ou Entreprise:** vous n'avez rien à choisir. Les
> installateur détecte votre édition et applique un profil approprié. Séjours à domicile
> et Enterprise ajoute plus de contrôles mais le noyau DNS / Tor est
> la même. Il fonctionne aussi bien par **Wi-Fi ou** Câble Ethernet. Détails
> [EDICIONES-WINDOWS.md](EDICIONES-WINDOWS.fr.md).

---

## Que voulez-vous installer

| Ordre du jour | À quoi il sert? | Obligatoire? |
|---|---|---|
| **AdGuard Home** | Il filtre la publicité, les logiciels malveillants et la télémétrie à partir de tout l'ordinateur. C'est le centre de la forteresse. | Oui |
| **Tor** | Fait apparaître les requêtes DNS avec trois serveurs chiffrés, de sorte que votre opérateur ne voit pas dans quels domaines vous postulez. | Oui |
| **GoodbyeDPI** | Il aide votre opérateur à ne pas bloquer les pages d'inspection du trafic (DPI). | Recommandation |
| **Node.js portable** | Il alimente la sentinelle qui détecte les domaines suspects et le générateur de trafic de duo. | Recommandation |

**Important:**cette forteresse protège**DNS consultations** (la «
) et pas toutes vos navigations. Votre trafic web régulier et
Les vidéos ne passent pas par Tor. Ce que vous obtenez est que votre opérateur ne voit pas ce que
domaines résoudre et que la publicité et les logiciels malveillants sont bloqués avant
Se connecter.

---

## Avant de commencer

Vous avez besoin:

- Un PC avec **Windows 10 ou 11 64 bits**.
- Un compte Windows avec la permission de l'administrateur .
- **Connexion Internet** (pour télécharger des programmes).
- Entre **20 et 40 minutes**.
- Mot de passe de votre utilisateur Windows, si Windows le veut en téléchargeant
permis.

Ne le mettez pas dans une équipe de travail contrôlée par votre entreprise: politiques
entreprise peut bloquer le changement DNS. Il n'est pas compatible avec
**point d'accès mobile** Windows (l'installateur désactive `SharedAccess`,
). Le basculement USB fonctionne.

---

## Installation à une étape (recommandée)

1. Télécharger ce dépôt et l'acheter n'importe où (par exemple)
- `C:\fortaleza`).
2. Double-cliquez sur **`INSTALAR-TODO.cmd`**.
3. Acceptez l'avis de Windows.
4. Attendez. A la fin, `C:\AdGuardHome\PANEL-CREDENCIALES.txt` sera ouvert pour voir le
mot de passe utilisateur et panneau.

`INSTALAR-TODO.cmd` télécharger seulement à partir des pages officielles:

| Ordre du jour | Que fait l'installateur |
|---|---|
| AdGuard Home | Télécharger, décompresser et créer votre utilisateur sans ouvrir votre navigateur |
| Tor | Téléchargez et laissez le groupe d'experts à `C:\Tor` |
| GoodbyeDPI | Télécharger et laisser sur `C:\GoodbyeDPI` (recommandé) |
| Node.js portable | Installez-les dans `C:\AdGuardHome` (facultatif) |

Ensuite, appliquez la forteresse, installez les services et vérifiez le résultat.
À la fin demander si vous voulez **Snort** (facultatif). Si tu dis non, je ne sais pas.
Installez n'importe quoi sur Snort.

Le mot de passe du Groupe reste à `C:\AdGuardHome\PANEL-CREDENCIALES.txt` et
`config\.env`. **n'est pas écrit dans les journaux d'installation.** Pas besoin
utilisant `C:\fortaleza`: L'installateur fonctionne depuis n'importe quel dossier.

## Examen manuel en 6 étapes (avancée)

1. Télécharger ce dépôt et le décompresser dans `C:\fortaleza`.
2. Installez AdGuard Home et créez votre utilisateur dans votre assistant.
3. Décompressez Tor à `C:\Tor`.
4. Décompresser GoodbyeDPI à `C:\GoodbyeDPI` (recommandé).
5. Double-cliquez sur `INSTALAR.cmd` et attendez.
6. Vérifiez que tout est vert avec `COMPROBAR.cmd`.

---

## Étape 1 - Télécharger le dépôt (sans git)

1. Ouvrez cette adresse à votre navigateur:
<https://github.com/jpscalero/adguardhome-tor-dns-fortress>
2. Appuyez sur le bouton vert **`Code`**et sélectionnez**`Download ZIP`**.
3. Ouvrez votre dossier **Charge**. Voir un fichier appelé
`adguardhome-tor-dns-fortress-main.zip`.
4. Faites un clic droit et choisissez **pour tout extraire...**. Sous Windows 11 peut
être à l'intérieur de **Afficher plus Options**.
5. Dans la fenêtre qui apparaît, effacer le chemin qui met et écrit exactement:

   ```text
   C:\fortaleza
   ```

6. Appuyez sur **Extract**.
7. Ouvrez `C:\fortaleza` et vérifiez que l'intérieur sont `INSTALAR.cmd`,
`COMPROBAR.cmd` et le dossier `scripts`.

> Si dans `C:\fortaleza` vous voyez un autre dossier appelé
> `adguardhome-tor-dns-fortress-main`, monte dedans et bouge * * tout son
> contenu * * un niveau supérieur, de sorte que `C:\fortaleza\INSTALAR.cmd` existe.
> L'installateur a besoin de ce chemin exact.

Pas de compte GitHub ou installer autre chose pour cette étape.

---

## Étape 2 - Installez AdGuard Home et créez votre utilisateur

AdGuard Home est le programme qui filtre DNS. Nous les avons mis en premier parce que leur
L'assistant crée le mot de passe du panneau L'installateur du fort
Réutiliser.

> Si vous préférez ne pas le télécharger à la main, `INSTALAR.cmd` peut également télécharger ou
> mettre à jour `AdGuardHome.exe` (`v1.0.2`, cochée par SHA-256) automatiquement
> à `C:\AdGuardHome` et vous dire comment ouvrir votre assistant.

1. Ouvrez <https://github.com/AdguardTeam/AdGuardHome/releases/latest>.
2. Dans la section **Actifs**, téléchargez le fichier
**`AdGuardHome_windows_amd64.zip`** (64 bits).
3. Ouvrez le dossier de téléchargement, faites un clic droit sur le ZIP et sélectionnez
**Extrait tout...**.
4. Il écrit comme destination:

   ```text
   C:\AdGuardHome
   ```

5. Appuyez sur **Extract**. Vérifiez que c'est vrai.
`C:\AdGuardHome\AdGuardHome.exe`.
6. Faites **clic droit** dans `AdGuardHome.exe` et choisir
**Courez en tant que gestionnaire de**.
7. Si avis bleu **apparaît "Windows protégé votre PC"**, appuyez sur
**Plus d'informations → Exécutez cependant**. C'est normal avec les programmes.
Décharge de GitHub sans signature commerciale.
8. Une fenêtre noire s'ouvrira et votre navigateur sera
`http://127.0.0.1:3000`. Si elle ne s'ouvre pas elle-même, écrivez cette adresse au
navigateur.
9. Remplissez un assistant:
   - Il crée un utilisateur  (p. ex. `admin`).
   - Créer un mot de passe  et **s'inscrire pour**. Tu auras besoin d'elle deux fois plus.
   - Laissez les options qui viennent par défaut.
   - Si vous demandez au sujet du port DNS et dire 53's occupé, choisissez
**5353** et continue. L'installateur les corrige plus tard.
10. A la fin, vous verrez le panneau AdGuard Home. **Fermer la fenêtre noire**
(programme, mais pas navigateur) avec `Ctrl+C` ou `X`. Oui.
Demandez si vous voulez terminer le travail par lot, dites oui.
11. Vérifiez que le fichier a été créé
`C:\AdGuardHome\AdGuardHome.yaml`. S'il n'existe pas, répétez son assistant.

> **Ne pas installer actuellement AdGuard Home comme service. C'est ce que fait**.
> `INSTALAR.cmd` à la fin, lorsque la configuration est prête.

---

## Étape 3 - Décompresser Tor à `C:\Tor`

1. Ouvrez <https://www.torproject.org/download/tor/>.
2. Dans la section **Expert Bundy**, téléchargez la version**Windows**. Numéro
Téléchargez le navigateur Tor: pour ce guide vous avez besoin de *Groupe d'experts*, que
comprend `tor.exe`.
3. Décompresser le ZIP.
4. Créez le dossier `C:\Tor` et déplacez le contenu pour qu'il existe
Exactement:

   ```text
   C:\Tor\tor.exe
   ```

Si le ZIP crée un sous-dossier avec un nom long, entrez et bougez
**tous** à `C:\Tor`.

Pas besoin d'exécuter `tor.exe` à la main: L'installateur enregistre comme
Service et arrache-le.

---

## Étape 4 - GoodbyeDPI (recommandé, non requis)

GoodbyeDPI empêche certains opérateurs de bloquer les pages DPI. Si votre connexion
Il fonctionne bien et ne pas être censuré, vous pouvez manquer cette étape. DNS et Tor
Ils fonctionneront de la même façon, mais la dernière vérification affichera un `FAILED` à la section 7.
Il est attendu et n'affecte pas la vie privée du DNS.

1. Ouvrez <https://github.com/ValdikSS/GoodbyeDPI/releases/latest>.
2. Télécharger le fichier `.zip` depuis la version (pas le code source).
3. Décompresser le contenu dans:

   ```text
   C:\GoodbyeDPI
   ```

4. Vérifiez que l'intérieur sont `goodbyedpi.exe` et un fichier appelé
`service_install....cmd`.
5. Certains antivirus marquent GoodbyeDPI ou son pilote `WinDivert` comme un suspect.
C'est un faux positif connu pour sa technique. Si votre antivirus
Ça le bloque, tu peux omettre cette étape.
6. Si vous jouez contre la chaleur (Valeur / Vanguard, Easy AntiCheat,
BattlEye), GoodbyeDPI peut interférer. C'est comme ça que tu vois: DNS et Tor
Continuez à vous protéger.

---

## Étape 5 - Exécutez l'installateur

1. Ouvrez `C:\fortaleza`.
2. Do **double clic**dans**`INSTALAR.cmd`**.
3. Si Windows affiche **"Windows protégé votre PC"**, appuyez sur
**Plus d'informations → Exécutez cependant**. L'avis apparaîtra après
**Contrôle du compte utilisateur**: Appuyez sur**Si**. Si l'avis n'apparaît pas,
clic droit sur `INSTALAR.cmd` et sélectionnez **pour exécuter en tant que gestionnaire**.
4. Une fenêtre bleue s'ouvrira. C'est à propos de:

   ```text
   [1/5] Preparando el usuario y la contrasena del panel...
   [*] Leyendo el usuario creado por AdGuard Home...
   Escribe la contrasena del panel para 'admin':
   ```

5. Écrivez * * le même mot de passe que vous avez créé à l'assistant d'AdGuard
Accueil * * et appuyez sur `Enter`. Il devra demander deux fois pour éviter les erreurs. pendant
écrire et vous n'aurez rien à l'écran: Voilà comment les protéger.
les mots de passe. Si `config\.env` existait déjà, elle ne demandera plus jamais.
6. L'installateur fera le reste seulement:
   - pour télécharger ou mettre à jour AdGuard Home (`v1.0.2`, coché par SHA-256) si manquant ou actuellement dépassé;
   - copie votre utilisateur à la configuration blindée;
   - créer `config\.env` avec vos identifiants
   - Télécharger Node portable si manquant
   - neutralise le détournement du port 53
   - Configurer le DNS de l'équipement à `127.0.0.1`
   - crée des règles de pare-feu anti-évasion;
   - enregistrer le chien de garde, l'échec, l'analyseur et la rotation vérifiée (opt-in);
   - `ControlPort 9051` sécurisé à Tor pour les diagnostics de pont
   - ajoute les touches opt-in 2.1.0 manquantes à `config\.env` sans toucher vos identifiants.
   - installer et démarrer les services de AdGuard Home et Tor.
   - effectuer le contrôle final (28 points).

7. À la fin, le panneau AdGuard Home sera ouvert dans le navigateur. Entrez avec
L'utilisateur et le mot de passe que vous avez créé.

La première fois peut prendre plusieurs minutes car AdGuard télécharger les listes
Pour bloquer Tor. C'est normal que le dernier chèque soit en retard.
un point sort en jaune / rouge: Attends deux minutes et cours.
`COMPROBAR.cmd`.

### Ce que signifie chaque résultat

- **`OK` Vert**: Ça marche.
- **`AVISO` en jaune**: un module optionnel n'est pas actif (par exemple,
sentinelle si vous n'avez pas installé Node). Le DNS reste protégé.
- **`FAILED` en rouge**: C'est un mauvais point. Regardez la Section.
[Si quelque chose échoue](#si-quelque-chose-ne-va-pas).

---

## Étape 6 - Vérifiez quand vous voulez

1. Ouvrez `C:\fortaleza`.
2. Double-cliquez sur **`COMPROBAR.cmd`**.
3. Acceptez l'avis d'un administrateur.
4. À la fin, vous aurez un aperçu:

   ```text
   ✅ TODAS LAS PRUEBAS SUPERADAS (27/27): FORTALEZA 100% ACTIVA
   ```

ou

   ```text
   ✅ NÚCLEO CRÍTICO PROTEGIDO (25/27 servicios OK, 2 avisos...)
   ```

La deuxième phrase n'est pas une erreur: signifie que DNS et Tor fonctionnent et que
Juste un module en option.

### Contrôles manuels rapides

Ouvrez le panneau à <http://127.0.0.1:3000>. Les filtres  doivent apparaître à
Listes actives. À la configuration **→ DNS**, le mode doit être `parallel` et
en amont devrait commencer par `https://`.

Si vous voulez voir le bloc en action, ouvrez une console et lancez:

```powershell
nslookup doubleclick.net 127.0.0.1
```

La réponse doit être `0.0.0.0` ou une erreur de domaine inexistante. Si tu reviens
Une IP publique, les listes doivent encore être chargées ou AdGuard n'utilise pas la
C'est vrai.

---

## Si quelque chose ne va pas

### "Windows a protégé votre PC" ou "Windows a bloqué cette application"

Pressez **Plus d'informations → Exécutez cependant**. Ça arrive parce que
les fichiers sont téléchargés de GitHub et n'ont aucun signe commercial de paiement.

### "Je ne peux pas charger le fichier... parce que l'exécution des scripts est désactivée"

Ne pas exécuter `.ps1` en double clic. Utilisez toujours `INSTALAR.cmd`,
`COMPROBAR.cmd` ou `DESINSTALAR.cmd`: ils mènent la politique de
exécuter sans modifier la configuration du système.

### L'installateur dit qu'il nous manque `C:\AdGuardHome\AdGuardHome.yaml`

Vous n'avez pas encore terminé l'assistant de AdGuard Home. Retournez à
[étape 2](#étape-2---installez-adguard-home-et-créez-votre-utilisateur), créer utilisateur et
Ferme la fenêtre noire. Il a ensuite répété `INSTALAR.cmd`.

### "port 53 est occupé" ou AdGuard ne commence pas

Windows `SharedAccess` (ICS) réserve le port 53. `INSTALAR.cmd` lo
mais si quelque chose le réactive (une mise à jour, un point d'accès)
mobile), relancez `INSTALAR.cmd`. C'est sûr de le répéter.

### Je suis à court d'Internet après l'installation

1. Attendez 30 secondes: Les services peuvent commencer.
2. Exécutez `COMPROBAR.cmd` et voyez si AdGuard Home et Tor sont verts.
3. S'il manque encore, ouvrez `C:\fortaleza` et lancez cette commande à
console PowerShell console **comme gestionnaire**:

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\failsafe-dns.ps1 -Restore
   ```

Cela retourne le DNS à automatique et désactive les règles anti-évasion. C'est ça.
Réseau de sécurité: N'effacez rien.

### Le Comité n'ouvre pas à `http://127.0.0.1:3000`

Ouvrez une console PowerShell **comme gestionnaire** et vérifiez le service:

```powershell
Get-Service AdGuardHome
Start-Service AdGuardHome
```

Si aucun service n'existe, lancez à nouveau `INSTALAR.cmd`.

### La sentinelle sort à AVISO et le panneau fonctionne

Probablement que le mot de passe enregistré à `config\.env` ne correspond pas
Le Groupe spécial. Ouvrir `C:\AdGuardHome\config\.env` avec  bloc de note,
corrige et maintient la ligne `ADGUARD_PASSWORD=`. Réinitialisez ensuite l'équipement à
Que le chien de garde commence le sentinelle avec le bon mot de passe.

### GoodbyeDPI n'est pas installé ou l'antivirus le bloque

C'est facultatif. Vous pouvez omettre: DNS et Tor continueront de travailler. Si
vérifier le point 7 en rouge, attendu.

### Le point d'accès mobile de Windows ne fonctionne plus

C'est un résultat connu de la désactivation de `SharedAccess`. Le basculement USB
C'est bien. Si vous avez besoin d'un point d'accès mobile, lancer
`DESINSTALAR.cmd` et renouer le service avec:

```powershell
Set-Service SharedAccess -StartupType Manual
Start-Service SharedAccess
```

### Je veux rentrer.

1. Ouvrez `C:\fortaleza`.
2. Double-cliquez sur **`DESINSTALAR.cmd`**.
3. Acceptez l'avis et la confirmation d'un administrateur.

Défaire les tâches, les règles de pare-feu, le DNS et les politiques
les navigateurs. **Ne pas désinstaller** AdGuard Home Tor ni GoodbyeDPI et préserver votre
données et registres. Si vous souhaitez aussi les effacer, lancez PowerShell **en tant que gestionnaire**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\uninstall_fortress.ps1 -RemoveData
```

---

## FAQ

### Est-ce que ça me permet de naviguer dans Tor?

Pas du tout. Tor est utilisé pour DNS et pour AdGuard pour télécharger leurs listes
de blocus. Votre navigateur continue de se connecter directement aux sites Web. Aux
navigation Tor vous avez besoin de Tor Browser, c'est un autre programme.

### Pourquoi la première page prend-elle plus de temps?

Chaque bureau qui n'est pas cache croise trois sauts Tor (entre 200 et 800)
). Puis le cache d'AdGuard a répondu avec 0 de plus pour les domaines
fréquent.

### Puis-je utiliser mobile ou Smart TV avec cette protection?

Oui, mais ce guide ne met en place que l'équipement qui a été installé. Pour tout le réseau
Le DNS devrait être ouvert à l'IP local et le DHCP du routeur devrait être modifié. C'est un pas.
avancé et reste hors de ce guide.

### Qu'est-ce que `config\.env` et pourquoi je ne devrais pas le partager?

C'est le fichier où vous enregistrez le mot de passe du panneau et, si vous le configurez,
La clé de Gemini. Quiconque le lit peut contrôler votre DNS. L'installateur
Prenez des permis génériques, mais ne les mettez pas à GitHub et frappez-les dans une discussion.

### Quelle est la façon dont l'IV est mise en place?

Dans une nouvelle installation, l'installateur facile utilise `AI_MODE=off`: la sentinelle
Appliquer uniquement les règles locales et **n'envoie aucun domaine à** Internet. C'est vrai.
Vous aviez un `config\.env`, votre chemin reste. Si vous avez une analyse IA, éditer
`C:\AdGuardHome\config\.env` et sélectionner `aggregate` (un seul hachage de sel sort) ou
`full` (domaine complet uniquement pour la purification). Réinitialisez ensuite l'équipement:
Le chien de garde démarre le sentinelle seulement en commençant Windows.

### Puis-je mettre à jour le dépôt sans perdre la configuration?

Oui. Télécharger le nouveau ZIP, l'acheter dans un autre dossier et copier seulement le
Fichiers de dépôt que vous souhaitez mettre à jour (`scripts`, `launchers`,
- `docs`). Ne pas copier sur `C:\AdGuardHome\AdGuardHome.yaml` ou
`C:\AdGuardHome\config\.env`: Voilà vos informations et vos références. Plus tard
Réformes `INSTALAR.cmd` conserve à nouveau ce qui existe déjà.

---

## Fichiers qui créent l'installateur

| Itinéraire | C'est quoi? |
|---|---|
| `C:\AdGuardHome\AdGuardHome.yaml` | Configuration blindée AdGuard Home. |
| `C:\AdGuardHome\config\.env` | Pouvoirs des commissions et mode sentinelle. |
| `C:\AdGuardHome\AdGuardHome.yaml.bak-...` | Sauvegardez votre configuration précédente. |
| `C:\AdGuardHome\watchdog.heartbeat` | Le signe de vie du chien de garde. |
| `C:\AdGuardHome\failsafe.log` | DNS Security Network Record. |
| `C:\AdGuardHome\logs\` | La sentinelle et le leurre. |

Ne supprimez pas `config\.env` et `AdGuardHome.yaml` si vous souhaitez
installation.

---

## Cape facultative: Snort 2.9.x ids à Windows 11

Si vous voulez également une surveillance passive du réseau (Nmap scans, SSH, RDP, DNS / DoT, WPAD, mDNS / LLMNR) avec les alertes `ntfy` de Tor:

1. Installez **Npcap** (avec *Loopback Support*) et **Snort 2.9.x Win64** à `C:\Snort`.
2. Il est administrateur:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Vérifiez tout en double-cliquant **`COMPROBAR_SNORT.cmd`**. Pour enlever seulement Snort sans toucher AdGuard / Tor / GoodbyeDPI, exécutez `revert_snort.ps1` ([SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.fr.md)).
