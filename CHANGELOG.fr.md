# Changer de journal

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

Tous les changements notables à ce projet seront documentés dans ce dossier.

Le format est basé sur [Keep to Changelog](https://keepachangelog.com/es-ES/1.0.0/), et ce projet adhère à [Semantic Version](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 2027-01-01

### Version 3.0.0 — Forteresse DNS + Fortress XDR Local v4.5.2 + Snort 76 règles + Refonte Intégrale

- **Fortress XDR Local intégré (`fortress-xdr/`, v4.5.2) :** code source complet sans binaires ni modèles lourds dans Git : API loopback `127.0.0.1:18443` avec Bearer 256 bits, 4 moteurs ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) avec vérification SHA-256 fail-closed (`xdr_integrity.py`), 400 règles Sigma, YARA paresseux (TTL 120 s), lecteur **Sysmon natif `wevtapi.dll`** sans sous-processus PowerShell (`xdr_sysmon.py`), `<NetworkConnect onmatch="exclude">` opérationnel dans `sysmon-fortress.xml`, capteur **JA4 en streaming** (`tshark`), détecteur **DNS Bypass** (Sysmon 3 vs 22 + cache `Dnscache` + déduplication 60 s), **Memscan RWX** compatible HVCI, **Graphe Temporel** anti-FP, filtre strict de persistance registre et **LLM 8B à la demande** (`Foundation-Sec-8B` + Avocat du Diable) avec verrou `_start_lock`, nettoyage des orphelins `llama-server.exe` et **0 MiB de VRAM au repos**.
- **AI DNS Sentinel étendu (`scripts/ai_dns_*.js`) :** nouveaux modules `ai_dns_features.js` (18 signaux : DGA, phishing/homoglyphes, tunneling, Fast-Flux, beaconing), `ai_dns_baseline.js`, `ai_dns_feedback.js` (allowlist respectée), `ai_dns_llm.js` et `ai-fortress-triage.ps1`, avec passerelle vers Fortress XDR `:18443` et caviardage strict hors `AI_MODE=full`.
- **Snort IDS étendu de 56 à 76 règles (`config/local.rules`, `extras/snort/local.rules` et `threshold.append`) :** 20 nouvelles règles (`SID 1000114`–`1000133`) validées avec `snort.exe -T` couvrant les fuites DoH TCP/UDP `443` et SNI, les requêtes DNS UDP surdimensionnées (tunneling), les rafales DNS TCP, les fuites `.onion`, les ports C2 modernes (Cobalt Strike/Sliver/IRC), le mouvement latéral (WinRM `5985/5986`, WMI/RPC `135`, SMB `445`, Kerberos/LDAP), les LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) et les rafales NTP.
- **Durcissement ACL et stabilité réseau :** `Grant-Acl` (`scripts/repair-system.ps1`) et `Set-FortressPathAcl` (`scripts/fortress-health.ps1`) purgent automatiquement les ACE explicites résiduelles de comptes locaux (`S-1-5-21-...`) ; améliorations de la Phase 4l, Watchdog v3.1 gradué et rotation réactive dans `doh-tor-bridge.js`.
- **CI/CD, CodeQL v4, documentation et Roadmap :** workflows mis à jour vers des actions Node 24 épinglées par SHA + **CodeQL v4 (JavaScript + Python)**, **174 tests automatisés** (`140` guard + `11` IA + `3` admin + `20` XDR pytest), refonte complète en 12 langues de `README`, `ARCHITECTURE`, `THREAT-MODEL`, `ROADMAP-5.0.0`, `SNORT_WINDOWS_INTEGRATION`, `AUDITORIA`, `RELEASE-NOTES` et du Wiki GitHub, plus **28 Issues RFC (`#6`–`#33`)**, **5 Milestones** et `tools/sync-github-project.ps1`.

## [2.3.0] - 2026-12-21

### Version 2.3.0 — audit intégral 3–4k

- **Résumé exécutif** : consolide les phases d'audit intégral 3, 4 et 4b–4k (plus de 12 commits, de `1dba99e` à `87e2f21`) sur la base 2.2.10, avec confidentialité fail-closed, ACL Snort par portées, verrous globaux sans `Users`, DoH IPv6 dans nftables et documentation en 12 langues.
- **Bloquants résolus (F-01..F-31, par catégorie)** : sécurité et confidentialité (fail-closed par défaut, contrôle HTTP 2xx, assainissement des en-têtes, isolation SOCKS) ; concurrence et verrous (`Global\FortressStateLock`, watchdog, analyseur et failsafe) ; permissions et déploiement (ACL stricte vérifiée, `$LASTEXITCODE` contrôlé, `verify_snort.ps1` et `uninstall_fortress.ps1` déployés) ; Snort (threshold, mutex, règles et faux positifs) ; et qualité (CI, PSSA, i18n anti-stub et validateurs).
- **Changements de comportement** : le failsafe est fail-closed par défaut et l'urgence exige `FAILSAFE_ALLOW_FAILOPEN=1` ; l'ACL de `C:\Snort` s'applique par portées avec RX sur les scripts ; les mutex globaux suppriment `Users` ; `nftables-fortress.sh` bloque DoH IPv6 sur 443 TCP/UDP ; `install_fortress.ps1` et `setup-snort.ps1` déploient `verify_snort.ps1` et `uninstall_fortress.ps1` ; PSScriptAnalyzer reste à 0 bloquant.
- **Nouveaux fichiers** : `config/public_suffix_list.dat` (PSL réelle pour la sentinelle) et `verify_snort.ps1` déployé dans `C:\AdGuardHome` et `C:\Snort`.
- **Différés post-release** : F-25 (digests Docker), F-26 (risques inhérents), F-36 (nettoyage de l'hôte) et 4k-mini-3 (4 observations mineures).

## [2.2.10] - 2026-12-18

### Phases 4–4j — audit intégral, watcher Snort déployable et documentation (2026-12-20)

- **Phase 4 (`1dba99e`)** : correction forensique des défauts de l'audit `e8a597b` : failsafe par profil, ACL stricte dans `repair-system.ps1` et `protect-fortress.ps1`, IPv6 dans le failsafe, `event_filter` Snort et documentation des 7 règles de base en 12 langues.
- **Phase 4b (`4075f12`)** : correction ciblée : verrou dédié `Global\FortressAnalyzer` séparé du watchdog, `fortress-health.ps1` et verrous obligatoires dans `setup-snort.ps1`, et plan d'ACL Snort par portées.
- **Phase 4c (`2cb25ea`)** : `protect-fortress.ps1` construit les arguments `icacls` avec des autorisations séparées et propage le code de sortie ; `setup-snort.ps1` évite l'autocopie de `revert_snort.ps1`.
- **Phase 4d (`bfaf825`)** : autocopie de `watchdog.ps1` via `Copy-SnortRevertIfNeeded -FileName` ; `install_fortress.ps1` propage le code de sortie de `protect-fortress.ps1`.
- **Phase 4e (`4302a87`)** : `harden-env-acl.ps1` n'accorde pas Modify au propriétaire, retire son ACE et vérifie `$LASTEXITCODE` ; `install_fortress.ps1` propage le code de sortie.
- **Phase 4f (`e445c48`)** : `test_fortress.ps1` sépare échecs et avertissements, et sa sortie dépend uniquement de `$failCount` ; `install_fortress.ps1` vérifie sa sortie et termine par `exit 0` explicite.
- **Phase 4g (`81e22e5`)** : `Assert-SnortScriptNotUserWritable` autorise RX et ne rejette que les droits d'écriture des SID non privilégiés.
- **Phase 4h (`73c30ac`)** : `harden-env-acl.ps1` retire les ACE par SID privilégié et reste indépendant de l'élévation ; `setup-snort.ps1` redémarre `Snort_Notify_Watcher` après le déploiement du script mis à jour.
- **Phase 4i (`7a3744f`)** : `snort-notify.ps1` n'applique pas `icacls` sur `state` ni sur la file en tant que LOCAL SERVICE ; écrit le journal de démarrage avant l'initialisation de la file et capture l'échec avec `WARN`.
- **Phase 4j (cette branche)** : correctifs P0/P1/P2 (F-02..F-15, F-17, F-18) : ACL de `alert.ids` après rotation, `fortress-health.ps1` dans l'ACL avec RX, file atomique avec Modify, CI avec `npm test`, PSSA sans règles bloquantes, verrou dans `rotate-upstream.ps1`, watcher démarré après l'ACL avec Ready/Running et déclencheur de 5 min, surveillance des tâches Snort, `$LASTEXITCODE` dans ACL et intégrité, `InnerException` sans secrets, compteur `suppressedBySid` équilibré, `decoy_dns.js` sans compter `ENOTFOUND`/`ENODATA`, désinstallation des tâches Snort et RNG cryptographique ; documentation en 12 langues et 109 tests. Reporté à 4k : F-16, F-19, F-20, F-23..F-28 et le backoff exponentiel complet.
- **Phase 4l (cette branche)**: corrections v2.3.1 (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-13, A-14, A-15, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24, B-01 et D-01/D-02) : `decoy_dns` sans effet à l'import, `-RefreshNetwork` fermé avec `snort.exe -T`, IPv6 avec états et `::1` effectif, mutex avec propriété, sauvegardes ACL et secrets DPAPI fail-closed, manifest sélectif d'AdGuard Home avec sauvegarde et rollback, nftables atomique avec `nft --check`, CI Windows et 124 tests. Différé à v2.3.2 : A-08, B-02, A-25, A-26 et refactorisations.
- **Phase 4k (cette branche)** : F-29/F-30/F-31 (déploiement de `verify_snort.ps1` et `uninstall_fortress.ps1`, faux positif `2147946720` uniquement avec le watcher Running), F-16 (DoH IPv6 dans nftables), F-32 (PSSA sans exclusion `Invoke-Expression`), F-34 (avertissements lors de l'écriture de l'état), F-10 (backoff exponentiel 180/360/720 s), F-19 (tests de comportement), F-33/F-35/F-20 (docs 12 langues, 56 règles, 29/29, 109 tests). Reporté : F-25, F-26, F-28 et F-36.


### Phase 3 — correction forensique et validation (2026-12-19)

- **Failsafe et ACL** : règles vérifiées par profil et configuration, DNS IPv4/IPv6 avec états succès, partiel et échec, alertes hors verrou, résolution réelle après démarrage d'AdGuard, analyse CRLF de `.env` et ACL strictes vérifiées dans `repair-system.ps1` pour `config`, `data` et `logs`.
- **AI DNS Guard, Snort et concurrence** : quarantaine enregistrée après `set_rules` avec rollback et écriture atomique, validation RFC et PSL réelle, logs masqués, installation Snort dans les deux layouts avec échec explicite sans service, sidecar SHA-256 obligatoire, `Snort_NetRefresh` toutes les 15 minutes, mutex avec DACL explicite et cooldown GoodbyeDPI.
- **Dette technique et tests** : quoting curl corrigé, Decoy DNS moins bruyant (90–240 s par défaut), variables réseau Snort dynamiques et 59 tests Node avec simulations AI Guard, failsafe, mutex, ACL et layouts Snort dans `tests/fixtures`.

### Correction (vérification privée)

- **`scripts/asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` J'ai écrit `Password:` vide parce que la ligne 164 utilisait toujours `$Password` (éliminée de la migration vers `-InputFile`). Maintenant, utilisez `$panelSecret`, effacez la variable en mémoire juste après avoir écrit le fichier et vérifiez `$LASTEXITCODE` après `icacls` (si l'ACL échoue, supprimez le fichier et avortez avant d'écrire le mot de passe).
- **`scripts/snort-notify.ps1`**: Remplacé `S-1-5-32-519` SID inexistant par `S-1-5-32-544:F` (administrateurs) à l'ACL du fichier temporel `.curlcfg`. Le fichier est créé vide, avec `icacls` et seulement URL / token si `$LASTEXITCODE` est 0. Sinon, il est supprimé et renvoyé `acl-failed`. `Save-NotifyEnv` vérifie également ACL avant d'écrire `notify.env`.
- **`scripts/instalar-todo.ps1` et `scripts/preparar-config-inicial.ps1`**: Tout appel à `icacls` concernant des fichiers éphémères ou `.env` vérifie `$LASTEXITCODE` avant d'écrire des secrets.
- **`tools/check-ps-syntax.ps1` et `tools/check-ps-param-collisions.ps1`**: ils excluent `.git`, `node_modules` et `dist` et donc `npm run lint:ps` retourne 0 avec des dépendances installées. Le QI applique le même filtre au parseus, au BOM et au PSScriptAnalyzer.
- **`scripts/test_fortress.ps1`**: nouveau paramètre `-Pause` et pause finale automatique aux exécutions interactives (hors `COMPROBAR.cmd` / npm) pour lire le résumé 28 / 28 avant la fermeture de la fenêtre surélevée.
- **`tools/check-i18n.py` anti-stub**: Interdiction des marques sommaires, exigences Section Parité `##` (≥ 80%), longueur et paragraphes réels par rapport à l'espagnol et vérifie que `README`, `AUDITORIA`, `CHANGELOG` et `RELEASE-NOTES` ont été annoncés avec la version actuelle dans les 12 langues.
- **Traductions complètes**: Remplace 36 Abstracts `de` / `el` / `sv` par des traductions complètes des 12 familles et des variantes à jour `fr` / `zh` / `ru` / `pt` / `pl` / `it` / `ar` congelé à 2.2.3 `README.en.md` recommande `INSTALAR-TODO.cmd`; `AUDITORIA*.md` mis à jour en version 2.2.10.
- **Wiki**: 12 langues complètes pour toutes les pages techniques (avec couverture de résumé n°22) avec barre de sélection, sirène et liens internes valides.
- **Parité et fonctionnement**: `.gitattributes` définit `*.ps1`, `*.cmd` et `*.rules` à CRLF et `C:\Snort` SHA-256 Hashes correspondent à 100% à la Rep. `VER_SNORT.exe` (Visor WinForms de `jpscalero/snort-fortress` v1.1.0, sans signature) a été retiré de `C:\Snort` après appui et document. Multiple reformé avec `C:\AdGuardHome\AdGuardHome.exe` v1.0.2 (signal valide d'Adcare Software Limited) et documenter la différence avec une broche d'installateur v1.0.0.

## [2.2.9] - 2026-12-18

### Correction (sécurité et vie privée)

- **`scripts/snort-notify.ps1` échoué - fermé**: avec la `ViaTor` active ne rend plus la `https-direct` silencieuse (effacement effectif de l'IP vers `ntfy`). L'envoi direct nécessite explicitement `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1` Si Tor échoue, `[WARN]` avec du code et des événements en suspens avec un réattempt limité (`--max-time 8`), des lettres de créance randomisées de chaussettes (`IsolateSOCKSAuth`) et un cooldown de 60 g sont enregistrés avec un code et un événement en suspens. `config/.env.example` document `SNORT_NTFY_STRICT_TOR=1`.
- **Installation à vérification cryptographique (`scripts/descargar-componentes.ps1`)**: Les versions rapportées et SHA-256 (AdGuard Home v1.0.0, Tor Expert Bundy 16.0.4, GoodbyeDPI 0.2.2) et la validation Authenticode de la firme `AdGuardHome.exe` (`Adguard Software Limited`) avant de retirer ou de déployer toute anomalie avortée avec le code 1.
- **Zéro Commandes en ligne cachées**: `instalar-todo.ps1`, `asistente-adguard.ps1` et `preparar-config-inicial.ps1` reçoivent un mot de passe de fichier éphémère avec ACL `SYSTEM` / `Administradores` détruit à `finally`. `PANEL-CREDENCIALES.txt` et `.env` naissent avec ACL restreinte. Il supprime `-SkipEnvAcl`.
- **Stabilité (`scripts/failsafe-dns.ps1`)**: UDP DNS réel avec `TimeoutMs=6500` (plus grand que `upstream_timeout`), plusieurs tours avec `ProbeAttempts` / `ProbeDelaySeconds` et contrôle de service supplémentaire et SOCKS 9050 avant d'ouvrir les règles anti-évasion.
- **Snort unifié**: `1000103` (`dsize:>512`) et `1000110` - `1000112` (`pcre` lié à l'extension réelle) règles `snort-logrotate.ps1` purga login NSSM (conserve 10) et `snort-notify.log` mutex `Global\FortressSnortService` cassés entre `watchdog.ps1` et `snort-health.ps1` `setup-snort.ps1` enregistre `Snort_Health` et `AdminOnly=1` à Npcap `extras/snort/*` sont des enveloppes `scripts/` `verify_snort.ps1` et `snort-manager.ps1` alignées sur `jpscalero/snort-fortress` v1.1.0.
- **CI et PSSA**: Universal BOM UTF-8, `PSAvoidUsingPlainTextForPassword` / `PSAvoidAssignmentToAutomaticVariable` / `PSPossibleIncorrectComparisonWithNull` / `PSReviewUnusedParameter` à 0, `tools/check-version.py`, `tools/check-links.py` et `tools/check-i18n.py` intégrés.
- **Documentation**: Liens corrigés (`ROADMAP`, `LIMITS`), version cohérente 2.2.9 et**couvrent 12 langues** dans les 21 familles documentaires et dans le Wiki.

## [2.2.8] - 2026-12-18

### Correction

- **`scripts/test_fortress.ps1` sans administrateur produit de faux bogues (commit `e3487c3`)**: Lorsqu'il est exécuté à partir d'une console PowerShell non élevée, l'ACL protégée de `C:\AdGuardHome` n'a pas lu et consulté avec "Accès rejeté" et la suite marquée 21 / 28 même si l'équipement était correct (AVSO à la case 14 "Tâche non sécurisée" sans tâches détectables). ERREUR à la case 16 en vérifiant `AdGuardHome.exe` ERROR à la case 20 à `Get-Acl` / récupération FAILED à la case 21 avec « fosses modifiées » FAILED à la case 23 avec « pont d'arrêt »). Maintenant, le script vérifie s'il fonctionne en tant qu'administrateur (`WindowsPrincipal.IsInRole`) et si non, réagit dans une fenêtre surélevée avec UAC (`Start-Process -Verb RunAs`, `-NoExit` pour préserver la sortie) et se termine avec le code 1. si une élévation est annulée, indique utiliser `COMPROBAR.cmd` ou PowerShell comme administrateur. Check 16 utilise `$env:FORTRESS_DIR` (par défaut `C:\AdGuardHome`) et `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` pour éviter un avortement par autorisation. Aucun changement aux autres vérifications et `COMPROBAR.cmd`.

### Vérifier

- **Équipement réel (2026-12-18)**: `test_fortress.ps1`**28 / 28**et `integrity-check.ps1 -Verify`**49 fichiers inchangés** `integrity-check.ps1 -Create` a régénéré `fortress.manifest.json` et `config\baseline` après avoir déployé `C:\AdGuardHome\test_fortress.ps1`. CI et CodeQL vert à `main` (`e3487c3`).

## [2.2.7] - 2026-12-18

### Ajouté

- **23 nouvelles règles locales (`SID 1000090` – `1000112` Rev (1)**: SSH force brute (`1000090`) et RDP (`1000091`), balayage de port commun (`1000092`), SYN (`1000093`) et ICMP d'inondation (`1000094`) contre la machine protégée, accès à distance de l'extérieur du réseau local (`1000095`); les dépenses d'Internet effectuées par Telnet (`1000096`), FTP (`1000097`), SMB (`1000098`), RDP (`1000099`), SSDP/UPnP (`1000100`) et VNC (`1000104`); port arrière / C2 sortant (`1000101`) et innings (`1000102`); élevé (`1000103`); les utilisateurs `curl` (`1000105`), `wget` (`1000106`), PowerShell (`1000107`), `python-requests` (`1000108`) et `Go-http-client` (`1000109`); téléchargements `.exe` (`1000110`), `.ps1` (`1000111`) et `.bat` (`1000112`) par HTTP. Total général**55 règles** dans `config/local.rules` et `extras/snort/local.rules`.
- **Snort IDS Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: programme console avec 12 options (état, alertes, règles et recherche par SID, configuration, vérification, service, rotation, notifications ntfy, intégrité, rapport complet, tâches et aide détaillée) et `-Opcion N` directement avec `-Lineas`, `-Sid` et `-VerifyArgs`.
- Filtres antibruit **pour les nouvelles règles**: `extras/snort/threshold.append` et `C:\Snort\etc\threshold.conf` limitent chaque nouvelle DAI par source (60 g pour `1000090` - `1000095`, 120 g pour `1000096` - `1000112`).
- **Multicast local à `HOME_NET`**: `config/snort.conf.template` utilise `[__HOME_NET__,127.0.0.1/32,224.0.0.0/4]` pour que le LAN SSDP / UPnP ne coïncide pas avec `!$HOME_NET` et ne marque pas la règle `1000100`.

### Correction

- **Faux positif SSDP / UPnP**: La règle `1000100` a marqué le trafic local vers `239.255.255.250:1900`. en incluant `224.0.0.0/4` dans `HOME_NET` cesser d'alerter le multicast légitime.

### Vérifier

- **Snort 2.9.20 en production (2026-12-18)**: `snort -T` OK avec**55 règles**; `SnortIDS` `Running` et rapporté le tir réel de `1000090` (force brute SSH à Loopback), `1000101` (port 4444), `1000105` (courroie d'agent utilisateur) et `1000110` (téléchargement) `.exe`); SSDP local ne génère plus d'alertes `1000100`; `verify_snort.ps1`**28 / 28 OK** et gestionnaire directement testé (options 1-4, 10-12) et avec menu interactif.

## [2.2.6] - 2026-12-18

### Correction

- **Surveillance des snorts avec Rev 3 (`verify_snort.ps1`) Règles**: Le test HTTP envoie une requête avec `Host: wpad` pour activer le `1000071` SID (`content:"wpad"; http_header`), vérifie le `1000072` SID (`/wpad.dat` à `http_uri`) et déplace le test RDP (`1000040`) vers Loopback contre `$LOCAL_IP:3389`, qui est la destination réelle de la règle. Avant, RDP a été testé contre la passerelle et WPAD avec `Host: facebook.com`, donc les deux vérifications ont donné AVSO pendant que les règles fonctionnaient.
- **Règles locales unifiées (`config/local.rules`, `extras/snort/local.rules`)**: Les deux copies ont les mêmes règles de 32 rev3 à ASCII et utilisent `$GATEWAY_IP` dans DNS (`1000050` / `1000051`) au lieu d'une IP fixe. `scripts/setup-snort.ps1` et `scripts/instalar-snort-opcional.ps1` installent le même ensemble.

### Vérifier

- **Snort 2.9.20 production (2026-12-18)**: Service `SnortIDS` (`Automatic`, `Running`), `snort.exe` activé, `alert.ids` croissant, `Snort_Health`, `Snort_LogRotate` et `Snort_Notify_Watcher` tâches correctes, `integrity-check.ps1 -Verify` OK (49 fichiers) et `verify_snort.ps1`**28 / 28 OK**. Les permis hérités de `C:\Snort\snort-notify.ps1` ont été restaurés (uniquement permis `SERVICIO LOCAL` et un essai de poussée manuelle bloqué).

## [2.2.5] - 2026-12-18

### Correction

- **Défaillance DNS avec sonde de résolution réelle (`scripts/failsafe-dns.ps1`)**: ainsi que de vérifier que AdGuard Home ouvre le port 53 (TCP), fait une vraie consultation DNS (UDP 53 à `127.0.0.1`) des noms connus. Si AdGuard répond mais ne résout pas (pont DoH / Tor), passer à**mode d'urgence** (public DNS `1.1.1.1` / `1.0.0.1` et règles anti-démarrage) afin d'éviter de laisser des équipements sans Internet. Encore une fois, restaurer seulement le mode forteresse (`127.0.0.1` + règles). Avant, une chute de Tor avec AdGuard vivant a laissé le DNS sans réponse et l'ordinateur sans Internet sans aucune urgence activée.
- **Réinitiation du tor par sortie échouée (`scripts/watchdog.ps1`)**: si un audit de bout en bout détecte la sortie de Tor à 2 audits consécutifs (bien que le port SOCKS5 9050 reste ouvert), réinitialisez le service `tor` avec une attente de 5 minutes entre le redémarrage. Une fois qu'il a été réinitié seulement si le port 9050 a été fermé.

### Vérifier

- **Équipement réel (2026-12-18)**: La suite `scripts/test_fortress.ps1` da**28 / 28**. Les scripts redéployés qui ont suivi les versions précédentes (`install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1`, `integrity-check.ps1`) ont été mis à jour, le SHA-256 avec `integrity-check.ps1 -Create` (49 fichiers) a été régénéré et `data\adguard-home.sha256` a été mis à jour pour le binaire signé AdGuard Home v1.0.2. DNS, HTTPS, Tor, DoH pont et chien de garde testés en fonctionnement.

## [2.2.4] - 2026-12-14

### Ajouté

- **Installation en une étape (`INSTALAR-TODO.cmd`)**: pour les débutants. Télécharger
AdGuard Home, Tor et GoodbyeDPI de leurs pages officielles, complété
Assistant de AdGuard Home par API (sans navigateur), appliquer forteresse,
installez les services et vérifiez le résultat. Snort est facultatif et
Question à la fin.
- **`scripts/descargar-componentes.ps1`**: télécharger et décompresser AdGuard Home,
Groupe d'experts Tor et GoodbyeDPI. Un powerful soutient `-SoloLista`.
- **`scripts/asistente-adguard.ps1`**: crée l'utilisateur et le mot de passe du panneau
avec `/control/install/configure` et conserve les identifiants à
`C:\AdGuardHome\PANEL-CREDENCIALES.txt`.
- **`scripts/instalar-todo.ps1`**: exécutez toutes les 8 étapes et écrivez
`instalar-todo.log`.
- **`scripts/instalar-snort-opcional.ps1`**et**`extras\snort\`**: intégrer
Snort seulement s'il est déjà installé. S'il manque, ils montrent le guide et ils ne manquent pas.
- **`LEEME-PRIMERO.txt`**: 4 pas à l'intérieur du paquet.

### Changement

- Les traductions exceptionnelles de `SECURITY`, `CONTRIBUTING`, `docs/ROADMAP`,
`docs/THREAT-MODEL` et `docs/LINUX` sont intégrés dans le dépôt en 10 langues.

### Sécurité

- Le mot de passe du panneau **n'est plus écrit dans les journaux d'installation**
(`instalar-todo.log`). Il reste seulement à `PANEL-CREDENCIALES.txt` et à
`config\.env`.

## [2.2.3] - 2026-12-14

### Ajouté

- **Intégration native de Snort 2.9.x Win64 IDS à Windows 11 (`config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Retraite en mode IDS passif sur l'adaptateur physique LAN via Npcap (`LoopbackSupport=1`, `checksum_mode: none`), coexistant avec `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`) et `tor` (`127.0.0.1:9050`).
  - 27 règles locales (`SID 1000001` – `1000081`) pour les domaines surveillés, CMI en LAN, scanners Nmap (SYN / FIN / XMas / NULL / Payload), SSH (`:22`), RDP (`:3389`), DNS / DoT en dehors de AdGuard / Tor, découverte locale (mDNS / LLMNR / NBT-NS) et attaque WPAD.
  - `SnortIDS` service persistant avec NSSM, surveillance et auto-récupération à `scripts/watchdog.ps1`, rotation automatique de log (`snort-logrotate.ps1`), 1-clic voucher (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) et reversion propre (`revert_snort.ps1`).
  - Notifications de poussée activées avec DPAPI (`LocalMachine`) et sujet `ntfy` haute entropie via Tor SOCKS5 (`snort-notify.ps1`) avec *limite de taux* (20 s / 60 s par SID et haut de tombola) et sanitisation interne IPv4 / IPv6 IQ.

## [2.2.2] - 2026-12-02

### Ajouté

- **Bootstrap AdGuard Home `v1.0.0` vérifié par SHA-256 (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**: télécharger ou mettre automatiquement à jour `AdGuardHome.exe` sur `v1.0.0` en validant son hachage officiel SHA-256, sauvegarder / retourner et vérifier `--check-config` sans toucher `AdGuardHome.yaml`, `.env` et `data/`.

### Changement

- **Docker mis à jour en AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: met à jour l'étiquette `adguard/adguardhome:v0.107.80` sur `adguard/adguardhome:v1.0.0` et l'image locale `fortress-tor:2.2.2`.

### Correction

- **False`AVISO` au contrôle de `AdGuardHome_Fortress_Failsafe` 14 (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: Enregistrez `-AtStartup` avec `-RepetitionDuration` 3650 jours, lancez `AdGuardHome_Fortress_Failsafe` après l'installation pour valider la première exécution en `SYSTEM`, et gérez `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) à la vérification 14 montrant le code hexadécimale s'il y avait un défaut réel.

## [2.2.1] - 2026-12-01

### Correction

- **Pare-feu avec profil `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)**: corrige le bloc de sortie `53/UDP+TCP` à propos de `unbound.exe` tout en active ou vérifie le profil récursif `privacy`, en ajustant les règles par profil (`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` et `--unbound-uid` dans `nftables`).
- Politiques et confidentialité de **Anti-DoH pour Brave (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: Expand `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` et `WebRtcIPHandlingPolicy` vers Brave (`HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`).
- **Remplissage des modèles AdGuard Home et Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)**: désactivé `hostsfile_enabled` et `handle_ddr`, `statistics.interval` a `24h` et ajoute des anti-défaillance (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` et `harden-short-bufsize: yes` dans Unbound.
- **Tor `torrc` tel que spécifié (`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (proposition 236), `MaxCircuitDirtiness 600` (10 min avec `IsolateSOCKSAuth`) et retrait de `CircuitBuildTimeout 10` ignoré par `LearnCircuitBuildTimeout`.
- **Sentinel AI avec TTL (`scripts/ai_dns_guard.js`) clair et mis en quarantaine**: `data/checked_domains.json` stocke uniquement les fosses `hmac:` avec du sel et TTL 24 h (migrant des fichiers hérités) et `blockDomain()` gère la quarantaine scellée avec expiration (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **Vérificateur externe des listes (`scripts/audit-filter-lists.ps1`)**: des caches de filtre inspectés à `data/filters` pour détecter les injections de `$dnsrewrite` ou les exceptions inattendues de `@@`.
- **Voir CSPRNG (`scripts/decoy_dns.js`)**: a remplacé `Math.random()` par `crypto.randomInt` avec une distribution triangulaire attachée au jitter.
- **No-risk `PATH` lanceur de détournement (`launchers/*.cmd`, `launchers/*.vbs`)**: Enlève le retour dangereux à `node` à `PATH` et ne cherche que des itinéraires de confiance absolue (fair-fermés).
- **Docker basculement (`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**: ajoute `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, `adguard/adguardhome:v0.107.80` et `fortress-tor:2.2.1`.
- **Cohérence documentaire et terminaison des lignes (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: `.gitattributes` pour les déterministes LF / CRLF, `SECURITY.md` entièrement en espagnol, documentation honnête de `privacy` (trafic racine) `53/UDP` et `Quad9 + Cloudflare` (configurable par `DOH_UPSTREAMS`) et la synchronisation du Wiki de GitHub en éliminant la mutation `ServiceDll`.

### Changement

-  **Nouvelle feuille de route unifiée `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)**: remplace et enlève les anciens `docs/ROADMAP*.md` et `docs/ROADMAP-3.0.0*.md`, en renforçant tous les jalons et les critères de sortie (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### Ajouté

- **Vie privée avancée de DoH / Tor (`scripts/doh-tor-bridge.js`) Pont**:
Retraite de `User-Agent` En-tête d'identification, ajouté *EDNS0 pavage*
(RFC 8467 à 128 octets avec `--padding-block`) pour atténuer
Analyse de la taille du paquet TLS / HTTP2 et rotation régulière des références
SOCKS5 RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`, 10 min).
- * * Authentification obligatoire en `ControlPort 9051` (`config/torrc.template`,
`scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
`scripts/watchdog.ps1`) * *: `CookieAuthentication 1` par défaut et helper
Partage `Get-FortressTorAuthCommand` (mot de passe ou cookie hexadécimal) avec
forte migration à travers `-EnsureControl`.
- * * Public - Bypass LoQ et DoH (`scripts/install_fortress.ps1`,
`scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
`scripts/linux/nftables-fortress.sh`) * *: ajoute un bloc clair de
DNS-over-QUIC (`853/UDP`) et le port `443` TCP / UDP directement à la résolution DoH
informations publiques sur Windows Firewall et `nftables`.
- * * figure de secrets DPAPI à `config/.env` (`scripts/protect-env-secrets.ps1`,
`scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js`) * *: chiffre au repos
clés sensibles (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, jetons d'alerte et
`TOR_CONTROL_PASSWORD`) avec `DPAPI:<base64>` (`LocalMachine`), déchiffrable à
vol par PowerShell et Node.js.
- Appel **de Rye AI à Gemini par Tor (`scripts/ai_dns_guard.js`)**:
`AI_USE_TOR=1` par défaut sur `generativelanguage.googleapis.com:443`
SOCKS5 `127.0.0.1:9050` en mode *Fail-fermé* (sans fuite directe à effacer).
- **Vérification Authenticode dans les binaires (`scripts/integrity-check.ps1`)**:
Le manifeste SHA-256 surveille actuellement `AdGuardHome.exe`, `node.exe`,
`unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` et `tor.exe`
statut et empreinte de signature Authenticode.
- * * Sécurité de la chaîne d'approvisionnement à GitHub (`.github/workflows/*.yml`,
`tools/check-mermaid.js`) * *: Tous les GitHub Actions définis par commit SHA
immuable, SLSA Provenance cryptographie atstation dans les versions
(`actions/attest-build-provenance`), analyse statique **CodeQL** pour
Sirène Valtifier JavaScript et Auto Diagram dans CI.
- **Suite élargie à 28 vérifications (`scripts/test_fortress.ps1`)**: ajoute
vérifier 28 (règles `ControlPort` authentifiées + `DOQ_853` / `DOH_IPs`).

## [2.1.0] - 2026-12-01

### Ajouté

- **documentation bilingue complète**: miroir (`*.en.md`)
documentation avec le sélecteur `[English](X.en.md) · [Español](X.md)` tout en maintenant
L'espagnol comme langue principale.
- **Puente Tor assisté (`scripts/tor-bridges.ps1`)**: détecte le bloc Tor
lecture `status/bootstrap-phase` par `ControlPort 9051` (migration indispensable
avec `-EnsureControl`) ou un défaut de fonctionnement persistant (`firstFailureAt`), et
appliquant `snowflake` ou `obfs4` après `tor.exe --verify-config`, copies
`.bak-bridges-*` et réversion avec `-Undo`.
- **Retraite en amont (`scripts/rotate-upstream.ps1`)** vérifiée: Essai
Résolution et DNSSEC (bit `AD`) à `5336` / `5350` / `5335` (`UPSTREAM_CANDIDATES`)
à `.env` dans `privacy` limité à `5335`). opt-in (`UPSTREAM_ROTATION=1`),
tâche quotidienne `AdGuardHome_Fortress_UpstreamRotate` (04: 00, système),
Invariants YAML stricts, `--check-config` et retour automatique.
- * * opt-in (`scripts/fortress-alerts.ps1`,
`scripts/fortress-health.ps1`) * *: `ntfy` (`https://` ou
`http://127.0.0.1` / `localhost`) et Telegram (TLS 1.2 +) lorsque le pipeline tombe,
Tor circuit cassé ou Failsafe va en urgence. Envoie juste du matériel, niveau,
code, message défini et heure UTC (jamais de requêtes) avec limite de taux
`ALERT_MIN_INTERVAL`.
- **Règles anti-évasion Linux (`scripts/linux/nftables-fortress.sh`)**: Tableau
`inet fortress` isolé par UID Tor numérique (`id -u` ou `--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` et `--status`.
- **Suite élargie à 27 vérifications (`scripts/test_fortress.ps1`)**: ajoute
24-27 vérifications (`privacy` sans tiers, alertes d'opt-in sans enquête, sortie / ponts
Tor et rotation sans dérive).
- * * Contrôles préventifs à CI (`tools/check-ps-param-collisions.ps1`,
`.github/workflows/main.yml`) * *: Détection AST des collisions de paramètres
`[switch]`, `$scriptsToCopy`, `bash -n` / `shellcheck`
dans les scripts Linux et la cohérence des versions (`package.json` / `CHANGELOG` / `README`).

### Correction

- Intégration complète de `2.1.0` sur les correctifs de stabilité `2.0.7`
(Pont DoH / HTTP2, sentinelle, Decoy, analyseur, docteur, générateurs YAML)
et Docker) plus de correction `Get-FortressEnvValue` dans les clés `.env` vides,
collision `$check` à `tor-bridges.ps1` et écriture de passage unique
`rotate-upstream.ps1`.

## [2.0.7] - 2026-12-01

### Correction

- **Multiplication et stabilité du pont HTTP / 2 à `scripts/doh-tor-bridge.js`**:
Réutilise les sessions `ClientHttp2Session` activées par résolution avec
des poignées de main simultanées (`connectingPromise`), neutralise les rejets tardifs à
arrière-plan après `withCallerTimeout` pour éviter la chute
`unhandledRejection`, normalise l'ID transactionnel DNS dans les réponses DoH
cackled (RFC 8484), prend en charge le pipeling TCP sans fermer la prise avant un
`SERVFAIL` individu et écrit `doh-bridge-status.json` avec dossier sécurisé
avant les blocs de fichiers sur Windows.
- **Protection réseau, modèle et panneau `scripts/ai_dns_guard.js`**:
Chargement de `.env` avant le transfert de `AGH_PORT` (`3000` par défaut), utiliser l'en-tête
`x-goog-api-key`, appliquez toujours `heuristicVerdict` pour les erreurs ou les délais de
réseau vers Gemini (en fermant le contournement `'SAFE'`), passer automatiquement à
modèle (`gemini-2.5-flash-lite` <-> `gemini-3.5-flash-lite`) si
API retourne `HTTP 404`, pause balayage 31 minutes vers `HTTP 401/403/429` et
Réduit les marques de temps de `querylog` pour éviter les faux C2 positifs.
- **Protection contre les cascades et les boucles `scripts/decoy_dns.js`**: limites
résolution interne à `tries: 1`, maintient la boucle active avec disjoncteur
de 5 minutes comme AdGuard / Tor sont lents, corrige `BASE_DIR` déployé et
protège l'écriture atomique de `decoy-status.json` sur Windows.
- **`.cmd` et `.vbs` (`launchers/*`)** pichet: corrige l'écrasement de
`FORTRESS_DIR` en mode dépôt, normalise les terminaisons de ligne CRLF et unifie
La délégation VBScript à `.cmd` avec `node\node.exe` portable sous `SYSTEM`.
- * * cache vide et autoguérison fausse positive à `scripts/watchdog.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/fortress-health.ps1` et `scripts/failsafe-dns.ps1` *:
supprime `Clear-DnsClientCache` inconditionnel toutes les 60 / 120 s s s'il n'y a pas
Réparations, `5350` avec `.onion` comme pont `5336` est activé
(prévenir la fausse dégradation et préserver `5336` sauf `-AllowUpstreamFallback`),
Expand timeouts environ Tor à 12 s avec contrôle de sortie à `443` si un
le noeud rejette `80` et s'attend à un arrêt effectif de `AdGuardHome` avant
écrire `AdGuardHome.yaml`.
- * * Cohérence avec les ACL, tuteur et installateur (`protect-fortress.ps1`,
`watchdog-guard.ps1`, `install_fortress.ps1`, `integrity-check.ps1`,
`repair-system.ps1`, `uninstall_fortress.ps1`) * *: mettre à jour le manifeste
comme il existe déjà bien que `-SkipProtection` (évitant les réversions de
), continue de lire S4U à `data` / `logs`, crée des règles de blocage
directement `443` pour `AdGuardHome.exe`, supprime les tâches dual et seulement héritées
démarre `unbound` au profil `privacy`.
- * * Diagnostic positif faked (`scripts/fortress-doctor.ps1`,
`scripts/fortress-health.ps1`) * *: `Get-FortressProcessList` retourne toujours
un tableau (à PowerShell 5.1, un seul processus n'a pas été monté et `.Count`
Valeur `$null`), et le médecin analyse seulement les 15 dernières minutes de log
(et depuis le début du pont actuel) au lieu des erreurs de la veille.
- * * Recharger le nouveau code (`install_fortress.ps1`,
`protect-fortress.ps1`) * *: arrêter le pont avant le lancement
(`-MultipleInstances IgnoreNew` oublié startup), récite chien de garde,
sentinelle et attirer et fixer les éléments root avec ACL vide.
- Modèle Gemini **par défaut**: `gemini-3.5-flash-lite` (avec dossier)
automatique à `gemini-2.5-flash-lite` avant `HTTP 404`).
- **Docker Profile et générateurs YAML (`docker/*`, `tools/*.js`)**: ajoute
`healthcheck` au side-car `doh-bridge` avant de démarrer `adguardhome`, réparations
la section supérieure YAML se partitionnant à `tools/generate_config.js`
et `tools/build_master_fortress.js` (sans double clé) et empêche
`tools/apply_*.js` et `tools/update_adguard_settings.js` injectent des bootstraps ou
public en amont de Tor.

## [2.0.6] - 2026-11-30

### Éliminé

- **Messagerie privée Canal**: `scripts/alert-email.ps1`,
La génération SMTP et `.eml`. Le courrier électronique est une question distincte
Serveur DNS L'analyseur laisse les alertes à
`data/analyzer-events.jsonl` et `analyzer.log`.

### Changement

- Analyseur **(`scripts/fortress-analyzer.ps1`)**: supprime le paramètre
`-NoEmail` et toutes les dépendances du canal postal. Réparations, état
et les événements ne changent pas.
- Paquet **Version**: `2.0.6`.

## [2.0.5] - 2026-11-30

### Ajouté

- **Analyseur en temps réel (`scripts/fortress-analyzer.ps1`)**: chacune
minutes avec statut JSON, événements JSONL et journal rotatif. Vérification des services,
DNS UDP / TCP, Chaussettes Tor / DNSPort, adaptateurs, règles anti-dérapantes, Heartbeat,
CPU, RAM, disque, IPv6 et les connexions directes d'AdGuard. Services de réforme,
DNS, pare-feu et mise à niveau; Redémarrer AdGuard après deux dysfonctionnements à froid.
- **Courrier privé (`scripts/alert-email.ps1`)**: SMTP avec TLS et mot de passe
DPAPI, message local `.eml` avec ACL privé et configuration Git gratuite
`config/alert-email.json`. Sans SMTP / destinataire, un compte n'est pas inventé:
La chaîne est prête et disponible pour `.eml`.
- **Documentation (`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: opération,
statut, réparations, configuration SMTP, limites et modèle de confidentialité.

### Changement

- **Pont facultatif 5336**: le chien de garde, `fortress-health.ps1` et
vérifier 23 seulement si `AdGuardHome.yaml` déclare que
En amont. Le profil actuel (`127.0.0.1:5350`) ne génère plus de bogue
La validation par AdGuard d'un pont historique brisé n'est pas bloquée.
- Essai **`AdGuardHome_Fortress_Analyzer`**: enregistrement chaque minute à S4U,
caché avec une instance unique et une limite de cinq minutes. Il est éliminé à
Désinstaller.
- Paquet **Version**: `2.0.5`.

### Correction

- **DNS IPv4 / IPv6 à toutes les interfaces**: Failsafe, installateur et
`repair-system.ps1` fixer `127.0.0.1` dans tous les adaptateurs non-loopback avec
IP, y compris WiFi, virtuel et hors ligne. Ajouter `::1` seulement si la pile
IPv6 a été activé; avec `DisabledComponents=255` vous ne touchez pas IPv6 et il y a
C'est un protocole. IPv6 `fec0:...` DNS qui est resté à
Interfaces cachées.
- Essai **étendu** 17: demander IPv4 `127.0.0.1`, IPv6 `::1`, écouter
AdGuard à `::1:53` et une consultation par IPv6. reste une suite de
23 chèques.

### Documentation

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: portée, commandes
vérifier, les limites et la refonte de DNS par interface.
- Lisez-moi et mettez-vous à jour pour Wi-Fi et IPv6.

## [2.0.4] - 2026-11-28

Surveillance complète du fort à Windows 11 et correction des dysfonctionnements
Cela a empêché le 23 / 23.

### Ajouté

- **Vérification documentée (`docs/VERIFICACION-2026-11-28.md`)**: ligne de base
20 / 23, causes profondes, changements, preuves finales 23 / 23 et limites connues.
- Son DNS **robuste avec** Suite: Essais 4, 5, 6 et 18
`Test-FortressDnsQuery` avec timeout explicite, port et RCODE, au lieu de
`Resolve-DnsName -QuickTimeout` / `nslookup -port`.
- **Réparation consolidée (`repair-system.ps1`)**: ACL, règles d'entrée
3000 / 9050, tâches S4U, durcissement, un DNS actif et un collecteur.
- **DHCP diagnostic (`test-dhcp-mode.ps1`)**: DHCP avec les règles
Désactivé temporairement et toujours restaurer `127.0.0.1`.
- **Essai de dureté**: Essai 1 / 3 fixations rejetées en dehors de la boucle de retour Essai 2
demande de confirmer `IsTor` Test 14 nécessite un test actif de sécurité
Hash manquant Test 19 avertit si le chien de garde / gardien sont désactivés Test
21 Si `integrity-check.ps1` reste. La Suite Reforms Exlt 1 avec
Toute réforme FAILED / WARN `repair-system.ps1` sort 1 si DNS Non
C'est ça.

### Changement

- **Watchdog et** Guardian sont enregistrés auprès de l'utilisateur d'aujourd'hui chez S4U / Highest, et
comme SYSTEM, parce que `permcheck` d'AdGuard supprime SYSTEM de ACL.
- **`repair-system.ps1`** ne change que le système DNS avec `-SetSystemDns`
Je l'ai déjà mis à `127.0.0.1` à chaque course.
-  **installateur** copie `fortress-health.ps1`, `fortress-doctor.ps1`,
`dns-probe.js` et `set-adguard-upstreams.js`, et enregistrer la montre avec
Compte courant.
- **Test 17** retourne WRNA si les DNS sont automatiques: C'est l'activation.
final exceptionnel, pas un échec de la forteresse.

### Correction

- **Heartbeat old (Test 13)**: `watchdog.heartbeat` ACL et
montre active chien battement du coeur frais à 22-22 heures
- * * Accès refusé à `fortress.manifest.json` et
`edition-hardening.report.json` (essai 21) * *: Lecture par l'utilisateur ACL et
Manifeste reconstitué (38 fichiers).
- **NetBIOS en attente (essai 22)**: `network-hardening.state.json` avec écriture
pour les administrateurs `harden-network-protocols.ps1` EXIT 0. Nécessaire
Redémarrer pour une efficacité totale.

### Annexe

- Le DNS automatique (DHCP) ne résout pas tant que les règles sont activées
`AdGuard_Block_Outbound_DNS_UDP/TCP` (Programme = Tout état, RemotePort = 53)
fonctionnelle est `127.0.0.1` et `AdGuardHome_DNS_Failsafe` le garde. Ne pas être
désactiver sans plan alternatif.
- Le test DHCP contrôlé a confirmé que le routeur `192.168.0.1` rejette
DNS même avec un statut utilisateur pare-feu ouvert approuvé
`127.0.0.1` final.
- Paquet **Version**: `2.0.4`.
- Suite finale: **23 / 23**. Publié dans le `main` de
`github.com/jpscalero/adguardhome-tor-dns-fortress` avec
2.0.4. Aucune balise n'a été créée ou publiée automatiquement.

## [2.0.3] - 2026-11-26

Plaque de sécurité: fermer la découverte des noms et SMBv1, les avenues
Classes d'empoisonnement et d'identification sur les réseaux locaux.

### Ajouté

- * * Chargement des protocoles locaux
(`scripts/harden-network-protocols.ps1`) * *: LLMNR désactivé
(`EnableMulticast=0`), TCP / IP NetBIOS pour tous les adaptateurs
(`NetbiosOptions=2`), WPAD (`AutoDetect=0` et `DisableWpad=1`) et SMBv1
(serveur et client `mrxsmb10`). Enregistrer l'état original à
`network-hardening.state.json` et revendu avec `-Undo` `-DryRun` échantillon
L'état sans rien toucher.
- **Installation initiale (`docs/INSTALACION-FACIL.md`)**: étape un guide
étape pour ceux qui n'ont jamais utilisé GitHub, PowerShell et Tor avec des liens vers
télécharger, les avertissements de SmartScreen et la résolution de problèmes de base.
- **Installateur double clic (`INSTALAR.cmd`)**: se lève seul, prépare le
utilisateur créé à l'assistant de AdGuard Home, génère `config\.env`,
Télécharger le Node portable si manquant, appliquer la configuration et démarrer le
services. Il comprend `COMPROBAR.cmd` et `DESINSTALAR.cmd` pour les soins quotidiens.
- **Suite 22 vérifier**: vérifie LLMNR, WPAD NetBIOS et SMBv1.
- **Pont DoH-Over-Tor (`scripts/doh-tor-bridge.js`)**: Écoutez DNS à
`127.0.0.1:5336` (UDP / TCP) et l'envoyer au Quad9 par DoH à travers
`127.0.0.1:9050`, valider TLS et envoyer le bit DO.
AdGuard Home n'ouvre plus le DNS directement sur Internet.
- Essai de la suite **23**: vérifie le pont et ses auditeurs et que
AdGuard n'a aucune connexion directe établie à 53 / 443 / 853.

### Changement

- **installateur:** Nouveau modificateur `-SkipNetworkHardening`
réseau appliqué après la confidentialité du navigateur. Le profil DNS par
défaut passe à `tor` et enregistre la tâche `AdGuardHome_Fortress_DoHBridge`
avec répétition toutes les 5 minutes. `-SkipUnbound` omet actuellement seulement Unbound, pas la
Profil DNS.
- **Désinstaller:** d'effacer leur statut avec
`-RemoveData`.
- **Test Suite**: de 21 à 23 contrôles (22 réseaux locaux, 23
DoH / Pont Tor et fuites directes).
- Paquet **Version**: `2.0.3`.

### Correction

- **Fanga DNS par `http_proxy`**: AdGuard Home n'applique que `http_proxy`
Client HTTP. `dnsproxy` ne supporte pas `socks5://` en amont, donc
DoH est allé directement au Quad9 / Cloudfrare. Maintenant le `tor`, `speed` et
`censorship` cible le pont local `127.0.0.1:5336` Le pont est le seul
Il parle à `127.0.0.1:9050`. Pas de recul direct: si le pont tombe,
Le DNS est fermé. DNSSEC reste valide au Quad9 et `.onion` au 5350.
- **Bug `Resolve-DnsName -Port`**: PowerShell 5.1 n'a pas ce paramètre. Les
Les vérifications Unbound (`setup-unbound.ps1`) et Suite sont maintenant utilisées
`nslookup -port=...`, qui distingue également la réponse réelle du serveur.

### Notes sur les migrations

- La première manche autour d'un `AdGuardHome.yaml` plus tôt migre le bloc
DNS: garde les filtres, les utilisateurs et les autres clés, crée la sauvegarde et valide avec
`--check-config`. Si le pont n'écoute pas à 5336, le profil ne s'applique pas.
- NetBIOS et SMBv1 peuvent nécessiter une réouverture pour compléter le changement.
Désactivation SMBv1 casse des équipements très anciens (Windows XP / 2003 et certains NAS):
Utilisez `harden-network-protocols.ps1 -Undo` pour revenir.

## [2.0.2] - 2026-11-25

Fermeture opérationnelle de la dette de 2,0.1 et saut de la phase 5: la forteresse et
Cela ne dépend pas d'un tiers résolveur et résiste mieux aux manipulations locales.

### Ajouté

- * * Solution répétitive elle-même (`config/unbound.conf.template`,
`scripts/setup-unbound.ps1`) * *: Unbound n'entend que `127.0.0.1:5335`,
résolution à partir de la racine, valide DNSSEC avec ancre de confiance RFC 5011 et
écrire le journal des requêtes. L'installateur vérifie le SHA256 du ZIP officiel et
service ou tâche d'enregistrement; Monsieur. `-Undo` s'est retiré.
- Profils DNS de **(`scripts/apply-dns-profile.ps1`)**: `privacy` (récursif)
), `speed` (DoH) et `censorship` (DoH avec chronométrage
pour les réseaux hostiles). Réécrire seulement le bloc `FORTRESS-UPSTREAM`,
créez une sauvegarde, valide avec `--check-config` et révérez si vous manquez. Nouveau
`DNS_PROFILE` à `config/.env`.
- **Cape anti-manipulation (`scripts/protect-fortress.ps1`)**: Solo ACL
lecture utilisateur à scripts / pichet et accès exclusif à
SYSTÈME / Administrateurs à `config`, `data` et `logs` récupération automatique à partir
AdGuardHome, tor, GoodbyeDPI et un chien de garde non lié avec répétition toutes les 5 minutes;
Règles de pare-feu pour 3000, 9050, 9051, 5350 et 5335.
- **Watchdog Guardian (`scripts/watchdog-guard.ps1`)**: toutes les 10 minutes
Vérifiez Heartbeat, récitez la tâche de regarder le chien si elle disparaît, commence
services, réactive les règles anti-évasion et restaure les scripts modifiés.
- **SHA256 (`scripts/integrity-check.ps1`) Intégrité**: multiples et copies de base
de Scripts et binaires `-Create`, `-Verify` et `-Restore`. La suite échoue si une
C'est un changement.
- Confidentialité des navigateurs **(`scripts/harden-browser-privacy.ps1`)**: Firefox
avec `privacy.resistFingerprinting` (UTC fuseau horaire, langue en -US),
l'isolement des cookies et des WERTC désactivés; Chrome / Edge sans cookies de
et avec DoH Expand. Réversible avec `-Undo`.
- Suite **avec 21 vérifications**: profil récursif, tâches renforcées, ACL et
Recouvrement des services, de l'intégrité et des règles.
- **Paquet CI:** travail qui compare `git archive` avec `git ls-files` de sorte que
un ZIP incomplet ne sera plus jamais publié.

### Changement

- Libération de **(`release.yml`)**: `workflow_dispatch` nécessite une balise `vX.Y.Z`
un existant, fait une vérification exacte, rejette les branches, calcule le titre
`# Fortaleza DNS <tag>` et vérifie le contenu de ZIP avant la publication.
- **installateur:** nouveaux modificateurs `-Profile`, `-SkipUnbound`,
`-SkipProtection` et `-SkipBrowserPrivacy`
La retraite et le tuteur vont avec l'exposition.
- **Désinstaller:** la protection, la confidentialité du navigateur et Unbound, et
supprime les nouvelles règles d'entrée.
- **Version du paquet:** `2.0.2`.

### Correction

- **Débloquer la dette 2.0.1**: la version manuelle ne peut plus
Branche `main` ou pour hériter du titre de la version précédente
de `docs/RELEASE-NOTES.md` avec l'étiquette réelle.

### Notes sur les migrations

- Rien n'a été mis dehors. Le profil par défaut reste `speed` et
Retraite `scripts\setup-unbound.ps1 -PackagePath <zip>` et après
`scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- La version `v2.0.0` devrait être supprimée manuellement à GitHub (`gh release delete v2.0.0`).
Des permis de dépôt sont requis et ne sont pas automatisés à partir du flux de travail.


- Préparation des pouvoirs **(`scripts/preparar-config-inicial.ps1`)**: Prise
le hachage bcrypt qui crée et injecte l'assistant de AdGuard Home
Harden template sans demander à l'utilisateur de modifier YAML ou de générer des hachages.
- **Services automatiques (`scripts/instalar-servicios.ps1`)**: et
démarrer AdGuard Home, Tor et, si disponible, GoodbyeDPI. Si GoodbyeDPI
C'est mauvais.
- **Windows Modifier les profils (`scripts/windows-edition.ps1`)**: détecte
Accueil, Pro, Pro pour les postes de travail, Pro Education, Education, Entreprise, LTSC,
IoT et Server assignent un niveau et décident quels modules de durcissement sont appliqués.
- **durcissement par émission (`scripts/apply-edition-hardening.ps1`)**: appliquer
Registre des pare-feu, registre des clients DNS et vérification du défenseur (ASR / NP / FCA)
dans Pro ou plus Vérifiez AppLocker, App Control, Creative Guard,
BitLocker, Hyper-V / Sandbox et Application Guard sans les activer; génère
`edition-hardening.report.json` et garde le statut réversible à
`edition-hardening.state.json`. Admettre `-DryRun`, `-Undo` et `-Edition`.
- **document d'émission (`docs/EDICIONES-WINDOWS.md`)**: matrice complète
par l'édition, l'explication Ethernet et les cas spéciaux (IPv6-seulement, portails)
Captivates, VPN, adaptateurs virtuels).

### Changement

- **`install_fortress.ps1`**: nouvelles `-EditionProfile` et
`-SkipEditionHardening` L'installateur affiche le profil trouvé, copie le
Modifier les scripts et appliquer le durcissement correspondant après DoH de
les navigateurs.
- **`install_fortress.ps1`**: nouveau modificateur `-SkipDiagnostics` pour
facile à installer exécuter vérification finale après le début
les services, plutôt que plus tôt.
- Suite de sonde **(`scripts/test_fortress.ps1`)**: montre comment
Windows et édition du résumé de durcissement sans modifier les vérifications
ajouts existants contrôle 17, qui vérifie que l'IPv4 DNS réel
Windows pointe vers `127.0.0.1` dans les adaptateurs physiques actifs.
- **Désinstaller (`scripts/uninstall_fortress.ps1`)**: Revérer le durcissement de
modifier avec `apply-edition-hardening.ps1 -Undo` avant de supprimer les données.

### Correction

- Module **Fage en forçant un profil d'édition**: `-Edition Enterprise` à
Une équipe Pro a activé le rapport Enterprise et à Home pourrait activer le
enregistrement de pare-feu, client DNS et ce même rapport, parce que ceux
les modules ont déclaré `Available = $true` et n'ont examiné que le niveau demandé.
Maintenant l'édition réelle coupe toujours le profil demandé (`Tier` ne dépasse jamais
`DetectedTier`) et chaque module vérifie également le niveau trouvé, donc un
Home Team ne dirige rien de Pro, Pro rien de l'éducation et aucun d'eux
Deux rapports d'entreprise. Le profil forcé au-dessus de l'édition
montre comme `(forzado, limitado a …)` avec un avis visible.
- **Accents et symboles corrompus sur la console**: Windows PowerShell 5.1
Il a écrit avec la page de code OEM et la suite a montré `T?nel`,
`Resoluci?n` et `???` dans l'entête. Le nouvel assistant
`scripts/console-utf8.ps1` corrige la sortie UTF-8 du processus et charge à partir
tous les scripts, donc `COMPROBAR.cmd` et les exécutions directes maintenant
afficher les accents et le bouclier correctement sans toucher à la configuration de
système.
- **Contrôle de gestion à `.cmd`**: `fltmc filters` est utilisé avec
lieu de `net session`, ce n'est pas fiable chez Windows Home.
- **BOM UTF-8 dans les scripts PowerShell**: ajouté l'en-tête au cinq
Les scripts qui ne les avaient pas et l'IC les vérifie maintenant à chaque course.
- Firefox **DoH (`harden-browser-doh.ps1`)**: le `policies.json` est écrit
sans BOM, une copie `.fortress-bak` est conservée avant changement et `-Undo`
restaurer cette copie ou supprimer seulement `DNSOverHTTPS` sans supprimer d'autres politiques.
- Services **(`instalar-servicios.ps1`)**: AdGuard Home installe depuis
propre dossier et script ne échoue plus si Tor, AdGuard ou GoodbyeDPI étaient
et peut être répété avec certitude.
- **Documentation**: La sortie du modèle de Readme reflète 16
vérification réelle, la description des résolveurs coïncide avec
Le modèle et l'avis des leurres sont documentés comme `AVISO`, et non comme `FAILED`.

## [2.0.1] - 2026-11-24

### Correction

- **Paquet de libération incomplète**: Le workflow a copié des dossiers avec un
liste manuelle et ZIP 2.0.0 sont sortis sans `docker/` et `.github/`
(50 rubriques de 62). Maintenant, nous utilisons `git archive`, ce qui fait exactement
les fichiers versés et on ne peut rien oublier.

## [2.0.0] - 2026-11-24

Consolidation de la production et amélioration des corrections de production
La vie privée est en suspens. Rien n'est supprimé: Tout ça marche encore.

### Ajouté

- Réseau d'échec **(`scripts/failsafe-dns.ps1`)**: vérifier toutes les deux minutes
avec sonde TCP au port 53. Restaurer les règles `127.0.0.1` et anti-évasion si
AdGuard a répondu et est passé à l'urgence (règles publiques DNS et non) sinon.
Ne jamais marcher sur un DNS étranger à la forteresse et soutenir `-DryRun`, `-Trace` et `-Restore`.
- **Retraite de secrets (`scripts/harden-env-acl.ps1`)**: supprime l'héritage
de `config/.env`, ne laisser que SYSTEM, Administrateurs et le propriétaire, et enregistrer
L'ACL originale avec `-Restore`.
- **Node portable vérifié (`scripts/bootstrap-node-portable.ps1`)**: télécharger
le ZIP officiel, vérifie SHA256 contre `SHASUMS256.txt` et le laisse à
`<fortress>\node` sans toucher au registre (prévient l'erreur 1603 de MSI).
- **Pitcher robuste**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
`ocultar_guardia.vbs` et `ocultar_decoy.vbs` résolvent les routes et `node.exe`
portable, aussi quand le chien de garde les dirige comme SYSTEM.
- **DoH du navigateur désactivé (`scripts/harden-browser-doh.ps1`)**: politiques
de Chrome, Edge et Firefox de sorte que AdGuard Home avec `-Undo` ne sautent pas.
- **`AI_MODE` à la sentinelle**: `off`, `local` (Olama), `aggregate` (hash avec
sel par défaut) et `full`. Chez `aggregate`, le domaine ne sort jamais de l'équipe.
- **Élargir les règles de lutte contre les fuites**: 853 / TCP (DoT) et 5353 / UDP
(mDNS) ainsi que 53 / UDP et 53 / TCP.
- Suite **avec 16 vérifications**: `.env` ACL, règles 853 / mDNS, fraîcheur de
Heartbeat, tâche difficile, politiques DoH et intégrité binaire.
- **Désinstaller (`scripts/uninstall_fortress.ps1`)**: Défaire les devoirs, les règles,
DNS, politiques et ACL avec `-DryRun` et `-RemoveData` en option.
- **Unité sans essais réseau (`tests/*.test.js`)**: entropie, apex, balise,
écriture locale et heuristique avec `node --test`.
- **CI réel**: Workflow PowerShell (syntaxe + PSScriptAnalyzer), Node
(syntax + tests), invariants de configuration, gitleaks, actionlint et
C'est Markdownlint. Sortie automatique par étiquette avec `SHA256SUMS`.
- **Modèles:** problèmes de bug et de mise à jour, modèle PR, `CODEOWNERS`,
`dependabot.yml`, tierce partie `NOTICE` et `docs/LIMITS.md`.
- Profil **Docker / Linux** dans `docker/` (AdGuard Home + Tor) et `docs/LINUX.md`.

### Changement

- **Watchdog sans boucles de relance**: vérifie les références et `AI_MODE`
avant de commencer la sentinelle, détecter le pichet volant et appliquer une
5 minutes de refroidissement. Élimine les fuites des processus `wscript` observés à
production (188 procédés).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, copies
de nouveaux scripts, enregistrement de Failsecure et ACL de `.env` à
fin de l'installation.
- **`torrc.template`**: `IsolateSOCKSAuth` à `SocksPort` et `ClientUseIPv6 0`
pour éviter les temps de circuit silencieux.
- **Suite**: de 10 à 16 vérifications et en-tête à jour.

### Correction

- **Feuille de lecture secrète**: L'ACL héritée de `config/.env` comprenait une
Récipient d'application SID (`S-1-15-3-...`) et permis de lire
Gemini et le mot de passe du Groupe pour les applications emballées.
- Sentinelle **sans références**: ne se relègue plus dans une boucle infinie
et attendre cinq minutes.
- **`AI_MODE=aggregate` sans code**: tombe à l'heuristique locale au lieu de
Échec.

## [1.0.0] - 2026-09-30

### Ajouté
- Tunnel **Tor SOCKS5 par En amont (`AdGuardHome.template.yaml`)**: Acheminer strictement toutes les requêtes DNS en amont vers le proxy local SOCKS5 de Tor (`[https://...] socks5://127.0.0.1:9050`), en veillant à ce que DoH résout ne jamais observer l'adresse IP réelle.
- **Suite diagnostique étendue à 10 tests (`scripts/test_fortress.ps1`)**: Surveillance automatique des ports 53 UDP, proxy SOCKS5 Tor (9050), Tor native DNS (5350), résolution locale, cartographie IP virtuelle `.onion`, bloc de télémétrie / dGA, pilote GoodbyeDPI, sentinelle, générateur de leurres et statut SharedAccess.
- Le rythme cardiaque et la résilience de **chez Watchdog (`scripts/watchdog.ps1`)**: Boucle centrale protégée contre les exceptions non contrôlées avec fichier `watchdog.heartbeat` pour vérifier les cycles perdus et le support de rotation du circuit Tor (`SIGNAL NEWNYM` au port 9051 via `TOR_CONTROL_PASSWORD`).
- **Vérification initiale et bassin de sièges interarmées (`scripts/decoy_dns.js`)**: Surveillance initiale de la connectivité `127.0.0.1` avec rétrocession exponentielle et diversification du trafic avec un bassin mixte (70% académique / 30% de trafic web populaire) pour atténuer les empreintes digitales.
- **Politiques de dépôt**: Addendum `SECURITY.md` avec une procédure de divulgation responsable et `CONTRIBUTING.md` avec des normes de codage UTF-8 avec BOM et TypeScript / JavaScript stdlib.
- **Documentation sur la réversibilité**: Nouvelle section `docs/WINDOWS_PORT_53_FIX.md` qui détaille les étapes pour restaurer la configuration originale de Windows et le service `SharedAccess`.

### Changement
- Paramètre portable **(`tools/*.js` et `launchers/*.vbs`)**: Remplacement des routes à code dur `C:\AdGuardHome` par `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` et résolution dynamique de routes par `FileSystemObject` sur tous les lanceurs silencieux VBScript.
- optimisation du couple **(`config/torrc.template`)**: Réglage de `MaxCircuitDirtiness 1800` (30 minutes pour éviter une surcharge de circuit), activation de `ControlPort 127.0.0.1:9051`, instructions de chiffrement `HashedControlPassword`, anticensure (`UseBridges`) et documentation de toutes les directives.
- Méthodes d'emballage **(`package.json`)**: Définition de `"engines": { "node": ">=18" }`, vérification des scripts, avis d'information à `postinstall`, liens vers le dépôt, bogues et page d'auto.
- **Arbitrage du port sécurisé 53 (`scripts/watchdog.ps1`)**: Liste blanche des processus autorisés (`dnscache`, `svchost`, `wslhost`, `wslrelay` et `AdGuardHome`) pour éviter les terminaisons accidentelles des services essentiels du système d'exploitation.
- **Client HTTP volé (`scripts/ai_dns_guard.js`)**: Agents HTTP / HTTPS dédiés (`keepAlive: false`, `maxSockets: 4`), la destruction forcée de prises de courant avec des erreurs de connexion ou de temps libre et la capture de `SIGINT` / `SIGTERM` signalisation pour l'arrêt à bascule.

### Correction
- Codification **UTF-8 avec BOM dans PowerShell Scripts**: Conversion de `install_fortress.ps1`, `watchdog.ps1` et `test_fortress.ps1` en UTF-8 au format BOM (`0xEF, 0xBB, 0xBF`), en résolvant l'erreur synthétique de blocage à Windows PowerShell 5.1.
- **Élimination de la mutation destructrice de `ServiceDll`**: La modification de `ServiceDll = ipnathlp.dll.disabled` à l'installateur a été éliminée en adoptant une solution claire basée sur `IcsDnsEnabled=0` et en éliminant les tigres non dégradés.
- **Traitement de `.env`**: Amélioration de l'analyse des expressions régulières des variables d'environnement pour omettre les commentaires et des citations claires en valeurs.
