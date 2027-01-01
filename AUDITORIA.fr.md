# 🔍 Audit technique complet - adguardome-tor-dns-fortress

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> **Note de version v3.0.0 (2027-01-01) :** audit en direct de production + intégration complète de **Fortress XDR Local v4.5.2** (Sysmon natif `wevtapi.dll`, `<NetworkConnect onmatch="exclude">` opérationnel, JA4 streaming sans timeouts, nettoyage des orphelins `llama-server.exe` avec **0 MiB de VRAM au repos**, cache `Dnscache` dans DNS Bypass, filtre de persistance réelle et anti-FP dans le graphe), extension de **Snort IDS à 76 règles** validées par `snort -T`, purge des ACE résiduelles (`S-1-5-21-...`) dans `Grant-Acl` et `Set-FortressPathAcl`, **CodeQL v4 (JS + Python)** et **174 tests automatisés + 29/29 vérifications en direct**.

> **Note de version v2.3.0 (2026-12-21) :** les constats F-01..F-31 des phases 3–4k sont regroupés dans la version 2.3.0 avec failsafe fail-closed par défaut, ACL Snort par portées, mutex globaux sans `Users`, DoH IPv6 dans nftables et PSSA à 0 bloquant.

> Date: 30 / 09 / 2026 · Dernière révision: 18 / 12 / 2026 (v2.2.210) · Réviser: Buffy (Codebuff) · Retraite: Équipe d'Antigravity DevOps · Statut: **100% corrigé et vérifier**

## Arrêt général
Toutes les constatations critiques (C1 à C7) et les améliorations (M1 à M20) ont été complètement corrigées. Les scripts PowerShell ont UTF-8 avec l'encodage BOM et la surveillance syntaxique passe avec 0 erreur dans PowerShell 5.1 et 7. Le modèle principal forme 100% du trafic DNS en amont via le proxy SOCKS5 de Tor. arbitrage de port 53 fonctionne avec une liste blanche stricte. Les clients de Node.js implémentent des agents HTTP dédiés, la gestion des signaux et le backoff; et la documentation comprend les politiques de sécurité, les risques opérationnels et le registre officiel des changements.

---

## CRITIQUES 🔴 (installation de rupture ou sécurité)

### C1. `install_fortress.ps1` ne peut pas être exécuté - sans BOM, PowerShell 5.1 le brise - `[CORREGIDO]`
- Solution **mise en œuvre:**Tous les scripts PowerShell (`scripts/install_fortress.ps1`, `scripts/watchdog.ps1`, `scripts/test_fortress.ps1`) ont été convertis en**UTF-8 avec BOM** (`0xEF, 0xBB, 0xBF`). Une étape `bom-check` a été ajoutée dans l'emploi GitHub Actions de `scripts` qui évalue automatiquement la présence de l'en-tête à chaque commit.
- **Vérification:** `[System.Management.Automation.Language.Parser]::ParseFile()` fonctionne avec succès sous PowerShell 5.1 et PS 7 sans avertissements et erreurs (0 erreurs).

### C2. Le modèle maître promet Tor mais le DNS ne passe pas par Tor - `[CORREGIDO]`
- Solution **mise en œuvre:** À `config/AdGuardHome.template.yaml`, toutes les directives `upstream_dns` ont été mises à jour au format proxy explicite:
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
Des photos pures ont été enregistrées à `bootstrap_dns` (`9.9.9.9`, `1.1.1.2`, `149.112.112.112`) et la distinction entre `http_proxy` (mises à jour et listes) et `upstream_dns socks5://` (trafic DNS réel) a été clairement documentée dans les commentaires de YAML.

### C3. `docs/WINDOWS_PORT_53_FIX.md` recommande de désactiver `ServiceDll` depuis SharedAccess - casse les fonctions Windows - `[CORREGIDO]`
- Solution **mise en œuvre:**La mutation `ServiceDll = ipnathlp.dll.disabled` dans `scripts/install_fortress.ps1` a été complètement éliminée. Chez `docs/WINDOWS_PORT_53_FIX.md`, la section sur la neutralisation destructrice a été supprimée et une section officielle de**Réversibilité et restauration** a été rédigée, documentant comment inverser les valeurs dans le registre Windows (`%SystemRoot%\System32\ipnathlp.dll`) et pourquoi `IcsDnsEnabled=0` avec élimination des tigres est la méthode claire et non invasive.

### C4. `watchdog.ps1` tue tout port 53 (sauf AdGuardHome) - `[CORREGIDO]`
- Solution **mise en œuvre:** Dans `scripts/watchdog.ps1` (section 2.5), une liste blanche sécurisée des processus système a été mise en place (`AdGuardHome`, `dnscache`, `dnsched`, `wslhost`, `wslrelay`). Le chien de garde ne force la détention (`Stop-Process -Force`) que s'il est clair que le processus appartient à `SharedAccess` (ICS) ou est lié au fichier `ipnathlp.dll`. Dans les autres cas, une entrée dans le journal est émise sans interrompre les processus du système.

### C5. `ai_dns_guard.js` ne ferme pas les connexions HTTP si la réponse n'atteint pas `end` - `[CORREGIDO]`
- Solution **mise en œuvre:** Dans `scripts/ai_dns_guard.js`, `aghRequest` et `askGemini` ont été refactorisés pour utiliser des agents `http.Agent` et `https.Agent` avec `keepAlive: false` et `maxSockets: 4`. Des lecteurs ont été ajoutés à l'événement `'aborted'`, la destruction forcée de sockets utilisant `req.destroy()` sur toutes les routes d'erreur / timeout et les gestionnaires d'effacement avec la signalisation `SIGINT` et `SIGTERM`.

### C6. `ai_dns_guard.js` reste avec les références de texte plat d'AdGuard à `.env` - `[CORREGIDO]`
- Solution **mise en œuvre:** Un analyseur de variables d'environnement plus strictes qui ignore les lignes de commentaires (`#` et `;`) et encourage les matches environnants a été mis en place. Les meilleures pratiques de sécurité ont été documentées à `SECURITY.md` et l'avertissement connexe a été ajouté à `config/.env.example`.

### C7. `torrc.template` a une directive sans effet réel + valeurs dangereuses - `[CORREGIDO]`
- Solution **mise en œuvre:** Dans `config/torrc.template`, `MaxCircuitDirtiness 600` a été mis à jour (préventant des circuits massifs), `ControlPort 127.0.0.1:9051` a été activé, la procédure d'authentification a été documentée à l'aide de `HashedControlPassword`, des commentaires détaillés ont été ajoutés pour chaque paramètre et le support `scripts/watchdog.ps1` (`Invoke-TorNewNym`) a été ajouté aux circuits tournants avec une forme contrôlée si `TOR_CONTROL_PASSWORD` a été établi.

---

## 🟡 IMPORTANTS (qualité, fiabilité, maintenance)

### M1. Le workflow CI existe sur votre disque mais PAS sur GitHub - `[CORREGIDO]`
- Solution **mise en œuvre:** Le workflow complet a été rédigé et validé à `.github/workflows/main.yml`, y compris la validation croisée de PowerShell (5.1 et 7), la vérification BOM, la syntaxe JavaScript avec `node --check`, l'analyse de sécurité statique et la validation des modèles YAML.

### M2. L'IQ scanne des secrets seulement à HEAD, pas historique - `[CORREGIDO]`
- Solution **mise en œuvre:** Le `gitleaks/gitleaks-action@v2` officiel avec `fetch-depth: 0` a été intégré au flux de travail de l'IC pour effectuer un audit de l'historique complet des engagements à la recherche de défis ou de défis.

### M3. `README.md` promet un test 10 / 10 qui a échoué dans une installation propre - `[CORREGIDO]`
- Solution **mise en œuvre:** `scripts/test_fortress.ps1` a été mis à jour pour classifier les modules optionnels basés sur Node.js (`ai_dns_guard.js` et `decoy_dns.js`) avec des taches jaunes d'information (`AVISO`), indiquant « DIY CRITICAL NUCLEO » lorsque les 8 services essentiels sont opérationnels.

### M4. `watchdog.ps1` n'a pas de limite de temps ni de gestion fatale des bugs - `[CORREGIDO]`
- Solution **mise en œuvre:** Le corps de la boucle principale de `scripts/watchdog.ps1` a été encapsulé dans des blocs `try/catch` globaux pour éviter les chutes silencieuses. Un mécanisme d'enregistrement continu à `watchdog.heartbeat` et la détection des cycles perdus (> 10 minutes) ont été ajoutés au démarrage.

### M5. `test_fortress.ps1` ne fait pas de distinction entre "service d'arrêt" et "port occupé par un autre" - `[CORREGIDO]`
- Solution **mise en œuvre:** Le port vérifie 53, 9050, 5350 et le statut SharedAccess imprime maintenant des diagnostics spécifiques avec les détails du PCIM, le nom du processus de conflit et propose des mesures correctives.

### M6. `decoy_dns.js` résout toujours contre `127.0.0.1` sans vérifier que AdGuard Home est en vie - `[CORREGIDO]`
- Solution **mise en œuvre:** La fonctionnalité `verifyConnectivity()` a été incorporée dans `scripts/decoy_dns.js` avec jusqu'à 5 ré-attentions et retraites exponentielles (5s à 30s) avant de commencer à envoyer des semis, en entrant en mode dégradé sans saturation des grumes si AdGuard Home n'était pas disponible.

### M7. `decoy_dns.js` ne varie pas suffisamment les domaines (ses propres empreintes digitales) - `[CORREGIDO]`
- Solution **mise en œuvre:** Le générateur a été élargi avec un deuxième groupe de domaines web populaires (`POPULAR_DOMAINS` news, e-commerce, streaming et technologie), distribuant les consultations à un ratio de 70 % de trafic académique et scientifique et 30 % de trafic web général avec jitter dynamique (20-55s).

### M8. `build_master_fortress.js` et `generate_config.js` ont des routes hardcore vers `C:\AdGuardHome` - `[CORREGIDO]`
- Solution **mise en œuvre:** Tous les outils de `tools/*.js` ont été paramétrés pour prendre en charge `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`, le support des arguments en ligne de commande, la détection dynamique de section après `user_rules` (évitant les coupes rigides par numéro de ligne) et la vérification de l'existence des fichiers sources.

### M9. `config/.env.example` utilise le format INI (`[TEMPLATE]`) que `ai_dns_guard.js` ne comprend pas - `[CORREGIDO]`
- Solution **mise en œuvre:** `config/.env.example` a été homogénéisé avec la syntaxe standard `CLAVE=VALOR` et l'expression régulière de lecture à `scripts/ai_dns_guard.js` a été améliorée pour éliminer les commentaires et les comks coupés.

### M10. `launchers/*.vbs` vise le hardcore `C:\AdGuardHome\` - `[CORREGIDO]`
- Solution **mise en œuvre:** Les trois fichiers VBScript (`start_ai_guard.vbs`, `start_decoy.vbs`, `start_watchdog.vbs`) utilisent désormais `WScript.ScriptFullName` et `Scripting.FileSystemObject` pour calculer dynamiquement le chemin du script à exécuter, en cherchant à la fois dans le répertoire actuel et les dossiers soeurs (`../scripts/`).

### M11. `package.json` n'a pas de scripts `engines` ou `license` bien visibles, ni d'installation - `[CORREGIDO]`
- Solution **mise en œuvre:** Les métadonnées ont été mises à jour à `package.json` en ajoutant les scripts `"engines": { "node": ">=18" }`, `test` et `test:health`, le crochet d'information `postinstall`, les champs `repository`, `bugs`, `homepage` et la licence MIT.

### M12. Pas de `CONTRIBUTING.md`, `SECURITY.md` et modèles de numéros - `[CORREGIDO]`
- Solution **mise en œuvre:** `SECURITY.md` (politique coordonnée de sensibilisation et de rapport privé) et `CONTRIBUTING.md` (normes de codage, exigences de la BOM de l'UTF-8 et conventions d'engagement) ont été établies.

### M13. Le wiki vit comme un sous-module manuel mais n'est pas enregistré comme un sous-module git - `[CORREGIDO]`
- Solution **mise en œuvre:** Le wiki réside dans son dépôt officiel dédié de GitHub Wiki (`adguardhome-tor-dns-fortress.wiki.git`) et reste synchronisé et canoniquement lié à partir du `README.md`.

### M14. `.gitignore` exclut `wiki/` mais ils suivent également les fichiers libres - `[CORREGIDO]`
- Solution **mise en œuvre:** `.gitignore` document avec précision l'exclusion des copies locales du wiki et empêche toute fuite d'identification, de fichiers cache ou de connexion.

### M15. Double et sans une source unique de vérité - `[CORREGIDO]`
- Solution **mise en œuvre:** L'architecture et le diagramme de modèle formel ont été établis à `docs/ARCHITECTURE.md` et sur le Wiki officiel et ont établi des références canoniques directes de `README.md`.

### M16. version manquante et changelog - `[CORREGIDO]`
- Solution **mise en œuvre:** Le fichier `CHANGELOG.md` a été créé suite aux spécifications *Keep to Changelog* et *Semantic Version* et a détaillé toutes les modifications apportées à la version 1.0.0.

### M17. Le README ne mentionne pas les risques de GoodbyeDPI - `[CORREGIDO]`
- Solution **mise en œuvre:**La section**"⚠️ Risques connus et limites d'exploitation"** a été intégrée à `README.md`, expliquant l'impact du conducteur WinDivert sur les systèmes anti-chaleur (Vanguard, BattleEye), latence initiale des consultations DNS par Tor et filtrage préventif des TLD à haut risque.

### M18. `torrc.template` manquant `UseBridges 0` explicite + `ClientTransportPlugin` - `[CORREGIDO]`
- Solution **mise en œuvre:** Des lignes directrices et des commentaires explicatifs ont été ajoutés à `config/torrc.template` sur la façon d'activer les ponts `obfs4` et le transport Connectable pour les environnements avec censure d'État du réseau Tor.

### M19. Les commentaires de `torrc.template` n'expliquent pas pourquoi chaque valeur - `[CORREGIDO]`
- Solution **mise en œuvre:** Chaque paramètre (`NumEntryGuards`, `ConnectionPadding`, `EnforceDistinctSubnets`, `AvoidDiskWrites`, `SafeLogging`) a maintenant des commentaires techniques détaillant son objectif cryptographique et opérationnel.

### M20. La `test_fortress.ps1` ne mesure pas la latence réelle par l'intermédiaire de Tor - `[CORREGIDO]`
- **Solution rejetée:** Il a été intégré dans le `scripts/test_fortress.ps1` un test d'extrémité actif `https://check.torproject.org/api/ip` via SOCKS5, en vérifiant en temps réel que la consultation est suivie par un noeud de sortie Tor officiel (`IsTor: true`).


## Annexe - durcissement par numéro de Windows (2026-11-25)

- **Objectif:** adapte le durcissement natif à Windows Home, Pro, Education et
Entreprise sans doubler ni affaiblir le noyau DNS / Tor.
- **Conception:** `scripts/windows-edition.ps1` détecte l'édition réelle par enregistrement
et calcule un niveau; `scripts/apply-edition-hardening.ps1` s'applique uniquement
et sauvegardez l'état d'origine pour les retourner.
- **Contrôles de sécurité:** AppLocker, Contrôle d'application / WDCA, Protection créative,
BitLocker, Hyper-V / Sandbox et Application Guard sont de **uniquement en lecture**. Je ne sais pas.
les applications de blocage et les fonctionnalités d'activation qui peuvent laisser de l'équipement
sans commencer. Defend est configuré comme un mode audit, jamais un blocus.
- **Réversibilité: Pare-feu**, DNS Enregistrement client et préférences de défense
sont restaurés avec `-Undo` Le désinstaller l'exécute automatiquement. Les
statut reste si une réversion échoue afin qu'elle puisse être testée à nouveau.
- **Surveillance locale: Profils** Accueil, Pro, Éducation et Entreprise
testé avec le mode `-DryRun` à Windows 11 Pro a été appliqué et inversé le profil
Pro et le profil Enterprise forcé, en vérifiant ce pare-feu, registre DNS,
Protection du réseau, accès contrôlé au dossier et règles ASR
Valeur originale.
- **Limites:** à Home n'a aucun module natif à appliquer. sur l ' éducation et
Les contrôles ImpLocker / Creative Guard d'Enterprise dépendent de
système ont ces caractéristiques. Le durcissement ne remplace pas une politique
Intune / GPO entreprise.

## Annexe - Révision 2.2.5: Disponibilité et vérification du DNS (2026-12-18)

Examen de l'incident 18 / 12 / 2026 (Tor no-end entre 11: 42 et 11: 52 UTC avec AdGuard Home en direct) et corrections publiées dans la version 2.2.5.

### H1. Le Failsafe n'a pas détecté "AdGuard vivant mais non résolu" - `[CORREGIDO]`
- **Cause:** `scripts/failsafe-dns.ps1` a seulement trouvé que le port 53 / TCP était ouvert. avec le pont DoH / Tor vers le bas, AdGuard Home a accepté la connexion mais n'a pas résolu les noms. L'équipement était sans Internet sans activer le mode d'urgence.
- Solution **mise en œuvre:**Failsecure effectue une vraie consultation DNS (UDP 53 à `127.0.0.1`) de noms connus. Si AdGuard répond mais ne résout pas, passez à**mode d'urgence** (public DNS `1.1.1.1` / `1.0.0.1` et règles anti-évasion désactivées). Résoudre une fois de plus, restaurer seulement le mode forteresse (`127.0.0.1` + règles).
- **Vérification:** `traza: adguard_53=True adguard_resuelve=True reglas=on servicio=Running` Profil DNS actif `tor` (Pont DoH 127.0.0.1: 5336).

### H2. Le chien de garde n'a pas réinitialisé Tor si la sortie a échoué avec le port 9050 ouvert - `[CORREGIDO]`
- **Cause:** `scripts/watchdog.ps1` ne réinitialise le service `tor` qu'une fois le port SOCKS5 9050 fermé. Un Tor d'automne avec un port ouvert (`Timeout SOCKS5` à `doh-bridge.log`) est resté inchangé.
- Solution **mise en œuvre:** si un audit de bout en bout détecte la sortie de Tor à 2 audits consécutifs, le chien de garde redémarre le service `tor` avec une attente de 5 minutes entre les redémarrages.
- **Vérification:** le chien de garde enregistre `[PIPELINE HEALTHY] Tor exit + puente + AdGuard + DNS OK` toutes les 5 minutes; `tor` et `AdGuardHome` comme `Running`.

### H3. scripts avancés d'intégrité anciens non mis à jour et multiples - `[CORREGIDO]`
- **Cause:** `C:\AdGuardHome` avait `install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1` et `integrity-check.ps1` en versions antérieures au 2.2.5 et le manifeste SHA-256 était 14 / 12. La suite `scripts/test_fortress.ps1` a donné 26 / 28: Le contrôle 16 (hachage binaire) et le contrôle 21 (hachages d'écriture) étaient manquants.
- Solution **mise en œuvre:**a été mis à jour dans la version du dépôt (copies `.bak-20261218-1345`), le manifeste avec `integrity-check.ps1 -Create` (49 fichiers, 2.2.5) a été régénéré et `data\adguard-home.sha256` a été mis à jour dans le binaire signé**AdGuard Home v1.0.2** (Hash SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`). Signature Authenticode valide chez Adcare Software Limited, print `32C54BF90362116E5EFE7219DABD1A5FCA64C7B9`).
- **Vérification:**`integrity-check.ps1 -Verify` → "Intégrité du correcteur: 49 fichiers inchangés" `scripts/test_fortress.ps1` Suite da**28 / 28** à Windows 11 Pro DNS à `127.0.0.1`, `example.com`, `www.wikipedia.org` et `www.cloudflare.com` résolution, `example.com` HTTPS avec code 200 et DoH 5336 pont opérationnel.

### Preuve de la version 2.2.5
- Sortie `v2.2.5` publié avec les soins `fortress-v2.2.5.zip`, `SHA256SUMS` et SLSA.
- Commettre la correction `01ba1b2` (étiquette `v2.2.5`) et engager la note de vérification `5ca42c1` à `main` CI et CodeQL en vert.
- Suite finale: **28 / 28** sur l'équipement réel.

## Annexe - Révision 2.2.6: Surveillance du SDI du snort (2026-12-18)

Examen de la production du SNO 2.9.20 et correction de la vérification, des règles et des permis du dator.

### H4. La vérification de Snort n'a pas coïncidé avec les règles de Rev 3 - `[CORREGIDO]`
- **Cause:** service `SnortIDS`, alertes et chien de garde travaillé (0 dysfonctionnements `verify_snort.ps1`) mais deux vérifications ont donné AVSO: La règle RDP (`1000040`, Rev 3) n'alerte que le trafic vers `$LOCAL_IP:3389` et le test les envoie à la porte de liaison. La règle WPAD TCP (`1000071`, Rev 3) recherche `wpad` à `http_header` et le test envoyé `Host: facebook.com` (couverture `/wpad.dat` par `1000072` SID). En outre, `config/local.rules` est restée à la Rev 2 (27 règles avec accents) tandis que `extras/snort/local.rules` avait la Rev 3 (32 règles avec un routeur IP fixe).
- **Solution rejetée:** `verify_snort.ps1` envoie une demande avec `Host: wpad` (SID) `1000071`), vérifie le SID `1000072` et RDP versus `$LOCAL_IP:3389` dans `\Device\NPF_Loopback` (SID) `1000040`). `config/local.rules` et `extras/snort/local.rules` sont identiques: 32 Règles Rev 3 à ASCII et `$GATEWAY_IP` à `1000050` / `1000051` et des copies ont été déployées à `C:\Snort\rules\local.rules` (avant sauvegarde, `snort -T` OK avec 32 règles et redémarrer `SnortIDS`).

### H5. `C:\Snort\snort-notify.ps1` sans autorisation pour les administrateurs et le système - `[CORREGIDO]`
- **Cause: Le fichier** avait une ACL explicite uniquement pour `SERVICIO LOCAL:(RX)`. Le watcher a fonctionné (sous la forme de `SERVICIO LOCAL`), mais le test manuel `snort-notify.ps1 -Test` a échoué avec "Rejected Access" et la vérification 6 de `verify_snort.ps1` a donné FAIL.
- Solution **mise en œuvre:** `icacls C:\Snort\snort-notify.ps1 /reset` récupère les permis hérités de `C:\Snort` (utilisateurs RX, service LOCAL RX, administrateurs F, SYSTEM F) Les autres fichiers `C:\Snort` ont déjà eu ACL correcte.
- **Vérification:** le test de poussée manuel retourne `OK: Notificacion manual enviada via tor-socks5`.

### Note de répétition (`threshold.conf`)
- `extras/snort/threshold.append` limite chaque SID par origine entre 60 et 300 s. Pour exécuter `verify_snort.ps1` deux fois à l'intérieur de cette fenêtre cause un SID invisible AVIDOS (n'est pas un bug IRS). Après avoir redémarré `SnortIDS` ou attendre 5 minutes, passer avec **28 / 28 OK**.

### Preuve de la version 2.2.6
- `SnortIDS` `Running`, `snort.exe` actifs, `alert.ids` en croissance, emplois `Snort_Health`, `Snort_LogRotate` et `Snort_Notify_Watcher` C'est exact. `integrity-check.ps1 -Verify` OK (49 fichiers), `test_fortress.ps1` **28/28**et `verify_snort.ps1`**28 / 28 OK** (y compris le test de poussée) `ntfy`.
- Engagement de correction à `main` CI et CodeQL en vert.

## Annexe - Révision 2.2.7: Expansion et gestionnaire (2026-12-18)

### H6. Couverture positive limitée et fausse SSDP - `[CORREGIDO]`
- **Cause:** l'IRS n'avait que 32 règles locales (SID `1000001` - `1000081`), sans détection de force brute SSH / RDP, scans lents, ICMP d'inondation, accès à distance, protocoles dangereux, ports de porte arrière, exfiltration ICMP, utilisateurs-agents et téléchargements HTTP. La règle `1000100` (SSDP / UPnP) marquait également le multicast local légitime à `239.255.255.250:1900`, car `!$HOME_NET` n'incluait pas la gamme multicast.
- **Solution rejetée:**23 nouvelles règles (SID) `1000090` – `1000112` Rev 1) à `config/local.rules` et `extras/snort/local.rules` (56 au total) `event_filter` par origine à `extras/snort/threshold.append` et `C:\Snort\etc\threshold.conf` (60 s ou 120 s) et `HOME_NET` ont augmenté avec `224.0.0.0/4` à `config/snort.conf.template` et `snort.conf` déployés. `snort -T` avec**56 règles**.
- Vérification **: L'incendie réel de** à partir de `1000090` (6 + SYN à `$LOCAL_IP:22` à Loopback), `1000101` (SYN au port 4444), `1000105` (courroie utilisateur-agent) et `1000110` (URI `.exe`) local SSDP ne génère plus d'alertes `1000100`.

### H7. Sans programme unifié de gestion - `[AÑADIDO]`
- **Solution rejetée:** `GESTOR_SNORT.cmd` (pitcher avec UAC) et `snort-manager.ps1` (console, ASCII, menu et mode direct) `-Opcion N` avec `-Lineas`, `-Sid` et `-VerifyArgs`) avec 12 options: état général, alertes et résumé SID, règles et filtres avec recherche SID, configuration, vérification complète, surveillance de service, rotation, notifications ntfy, intégrité et Suite, rapport complet `C:\Snort\log` et assistance détaillée.
- Vérification **: Options**1-4, 10-12 directement et menu interactif (12 → 0) avec sortie correcte; `verify_snort.ps1`**28 / 28 OK**.

### Preuve de la version 2.2.7
- `snort -T` OK avec **56 règles** `SnortIDS` `Running` `alert.ids` rapport de gestion testé en croissance généré par `C:\Snort\log\informe-snort-*.txt` `verify_snort.ps1` **28 / 28 OK**.
- Engager à `main` CI et CodeQL en vert.

## Annexe - Révision 2.2.8: `test_fortress.ps1` sans administrateur (2026-12-18)

### H8. La Suite a donné de fausses erreurs en courant sans privilèges - `[CORREGIDO]`
- **Cause:**`scripts/test_fortress.ps1` n'a pas vérifié si la session était un administrateur. La `C:\AdGuardHome` ACL a refusé de lire `AdGuardHome.exe`, `Get-Acl` et `integrity-check.ps1` et le processus de pont DoH (SYSTEM) n'était pas visible en tant que PowerShell non élevé (par exemple `...\adguard dns\scripts\test_fortress.ps1`). La suite a donné**21 / 28** avec de fausses erreurs ou des avertissements dans les contrôles 14 (Tâche « Non enregistré » de Failsafe), 16 (`Test-Path` avec « Accès refusé » à `AdGuardHome.exe`), 20 (`Get-Acl` / Récupération avec « Opération invalide »), 21 (« hachage modifié ») et 23 (« pont stoppé »). Le service, les tâches, le pont et le manifeste avaient en fait raison.
- Solution **mise en œuvre: Vérification du gestionnaire de** au début (`WindowsPrincipal.IsInRole`) Si elle n'est pas élevée, le script sera réédité dans une fenêtre surélevée avec UAC (`Start-Process -Verb RunAs`, `-NoExit`, `-File $PSCommandPath`) et renvoyé le code 1. Si le CAU est annulé, indiquez en utilisant `COMPROBAR.cmd` ou PowerShell comme administrateur. Check 16 utilise `$env:FORTRESS_DIR` avec `C:\AdGuardHome` par défaut et `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`. Aucun changement aux autres vérifications et `COMPROBAR.cmd`.
- **Déploiement:** `scripts/test_fortress.ps1` mis à jour à `main` (commit `e3487c3`), copié à `C:\AdGuardHome\test_fortress.ps1` et synchronisé à des copies de travail locales. `integrity-check.ps1 -Create` a régénéré `fortress.manifest.json` et `config\baseline` (49 fichiers).
- **Vérification:**`test_fortress.ps1`**28 / 28**haute `integrity-check.ps1 -Verify`**49 fichiers** inchangés `snort -T` et `verify_snort.ps1` inchangés CI et CodeQL vert à `e3487c3`. Le chemin sans administrateur (UAC et fenêtre haute) n'a pas été lancé de manière interactive pour éviter d'ouvrir un UAC à la session de l'utilisateur. La syntaxe avec 0 erreurs et haute performance a été validée.

### Preuve de la version 2.2.8
- État de l'équipement après changement: `SnortIDS`, `AdGuardHome`, `tor`, `GoodbyeDPI` et `npcap` `Running` `AdGuardHome_Fortress_Failsafe` `Ready` (dernier résultat 0) et `AdGuardHome_Fortress_DoHBridge` `Running` tâche `test_fortress.ps1` **28 / 28** **49 / 49** intégrité CI et CodeQL vert à `main` (`e3487c3`).

## Clôture de la vérification v2.2.9 (2026-12-18)

- **Fail-fermé** vie privée: `scripts/snort-notify.ps1` n'a pas de Fallback silencieux vers `https-direct` avec Tor actif uniquement avec `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. 60's Backoff, `--max-time 8`, chaussettes rotatives et `[WARN]` construit.
- **Chaîne d'approvisionnement**: `scripts/descargar-componentes.ps1` set version et SHA-256 (AdGuard Home v1.0.0, Tor 16.0.4, GoodbyeDPI 0.2.2) et Authenticode valides de `AdGuardHome.exe`.
- **Secrets**: Mots de passe de fichiers utiles avec ACL exclusif (sans arguments CLI), ACL immédiat à `PANEL-CREDENCIALES.txt` et `.env`. Le commutateur `-SkipEnvAcl` existe comme option documentée de `install_fortress.ps1` pour omettre uniquement cet ACL.
- **Disponibilité**: `failsafe-dns.ps1` utilise la sonde UDP (`TimeoutMs=6500`) réelle, réatteste et contrôle de service / SOCKS 9050 avant l'urgence.
- **Sorit et qualité**: règles à l'écoute, logs NSSM tournants, chien de montre mutex / `Snort_Health`, CI avec BOM universel, bloqueur PSSA, liens, version et familles i18N 21 en 12 langues.

## Clôture de la vérification v2.2.10 (2026-12-18)

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` contenait `Password:` vide par référence résiduelle à `$Password`. Retraite avec `$panelSecret`, autorisation de mémoire et surveillance de `$LASTEXITCODE` après `icacls` avant d'écrire le mot de passe.
- **`snort-notify.ps1`**: Le SID `S-1-5-32-519` n'existe pas sur Windows. L'ACL de `.curlcfg` utilise désormais `S-1-5-18:F` (SYSTEM), `S-1-5-32-544:F` (administrateurs) et `S-1-5-19:R` (SERVICE LOCAL). Le fichier sera créé vide et doux et n'écrira URL / token que si `icacls` retourne 0. Si vous manquez, vous vous débarrassez et vous avortez.
- **Secrets et ACL**: `instalar-todo.ps1` et `preparar-config-inicial.ps1` vérifient `$LASTEXITCODE` avant d'écrire des secrets. `Save-NotifyEnv` appliquant le même modèle.
- **Lint**: `tools/check-ps-syntax.ps1` et `tools/check-ps-param-collisions.ps1` excluent `.git`, `node_modules` et `dist`. `npm run lint:ps` sort avec 0 avec `node_modules` présent. La LPFP et l'IC utilisent le même filtre.
- : `test_fortress.ps1` ajoute `-Pause` et une pause automatique dans les exécutions interactives.
- **i18n**: `check-i18n.py` interdit les résumés, exige la parité de section ≥ 80%, le rapport longueur / paragraphes et la version actuelle dans `README`, `AUDITORIA`, `CHANGELOG` et `RELEASE-NOTES`. 21 / 21 familles entièrement traduites en 12 langues et Wiki en 12 langues.
- **Opération en direct (vérifiée)**: `C:\AdGuardHome\AdGuardHome.exe` es**v1.0.2**(`--version`), SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`, firma `Valid` de `Adguard Software Limited` AdGuard Home**v1.0.0** (SHA-256 `538f3863...`) pour la broche de libération reducible. La différence est documentée: sur disque il y a signé v1.0.2 Une nouvelle installation utilise v1.0.0 vérifié.
- **`VER_SNORT.exe`**: Formulaires Win non signés (`FileVersion 0.0.0.0`, SHA-256 `5CFD443D2A83D0A350C22A8C32FA273CB6F094C005F2E196D7679EABAE73D102`) de `jpscalero/snort-fortress` v1.1.1.1. Il s'est retiré de `C:\Snort` après son retour. `COMPROBAR_SNORT.cmd` et `GESTOR_SNORT.cmd` sont utilisés pour le déploiement conjoint.
- **Alertes réseau**: `1000060` / `1000061` / `1000062` / `1000070` observé dans `alert.ids` sont des fils synthétiques de `verify_snort.ps1` et mDNS provenant de voisins LAN (`192.168.0.93/.108/.115` et Link- local IPv6 `fe80::...` provenant d'autres équipements). L'hôte n'a pas d'IPv6 Link-local). `1000105` (User-Agent `curl`) correspond à des tests avec `curl`. Le durcissement local est appliqué: `EnableMulticast=0` (LLMNR), `AutoDetect=0` (WPAD), `NetbiosOptions=2` dans les adaptateurs actifs et `Dnscache\Parameters\EnableMDNS=0`.
- **EOL et Hashes**: `.gitattributes` établit le CRLF pour `*.ps1`, `*.cmd` et `*.rules` Les 9 fichiers partagés avec `C:\Snort` sont identiques SHA-256 (`match=True`).

## Annexe — Audit intégral 2026-12-19 (branche de travail)

Revue technique complète sur la branche `auditoria/integral-20261219` (base `52cd3ea`, version 2.2.10 inchangée). Les modifications sont dans des commits locaux et n'ont été ni déployées sur le système Windows réel ni publiées à distance.

### Défauts confirmés et corrigés

- **Failsafe fail-closed par défaut** : `failsafe-dns.ps1` conserve le DNS local et les règles anti-fuite lorsque AdGuard ne résout pas ; le mode d'urgence avec DNS public ne démarre qu'avec `-AllowEmergencyFailOpen` ou `FAILSAFE_ALLOW_FAILOPEN=1`, enregistre l'alerte après le changement d'état et réinitialise le DNS IPv6 `::1`.
- **Concurrence entre processus** : verrou partagé `Global\FortressStateLock` dans failsafe, watchdog, watchdog-guard et health ; mutex `Global\FortressWatchdog` et `Global\FortressFailsafe` ; modifications de `AdGuardHome.yaml`, des règles et des services sous le même verrou.
- **Alertes** : `fortress-health.ps1` et `snort-notify.ps1` valident le code HTTP 2xx, lisent stdout et stderr de façon asynchrone, isolent le circuit SOCKS par envoi, nettoient les caractères de contrôle et enregistrent l'état de rate limit sous mutex avec remplacement atomique.
- **AI DNS Guard et Decoy DNS** : en mode `aggregate`, aucun domaine n'est envoyé ni journalisé en clair ; le nom est validé avant blocage, la quarantaine est enregistrée après application des règles et de façon atomique ; le modèle de secours passe à `gemini-3.8-flash` ; les requêtes leurres utilisent un sous-domaine aléatoire pour contourner le cache et un résolveur partagé.
- **Snort** : `setup-snort.ps1` déploie `threshold.conf` et enregistre le SHA-256 de `snort.exe` ; `instalar-snort-opcional.ps1` ne se termine plus avec succès sans le service `SnortIDS` ; `snort-logrotate.ps1` utilise le mutex du service ; `revert_snort.ps1` préserve les entrées PATH postérieures ; `verify_snort.ps1` teste les règles HTTP contre un listener local sans trafic clearnet ; la règle de fuite DNS n'exclut plus la passerelle ; règle DoQ 1000113 ajoutée.
- **Permissions** : `data`, `logs` et `config` sont restreints à SYSTEM et Administrateurs dans `protect-fortress.ps1` et `repair-system.ps1`.

### Limites et travaux en attente

- Les tests exécutés sont unitaires et statiques (Node, Python et analyse PowerShell) ; aucun test dynamique n'a été exécuté sur DNS, pare-feu, Tor, tâches planifiées ou Snort en direct. La validation sur la machine réelle attend une autorisation et une fenêtre de maintenance.
- Snort 2.9 n'inspecte pas HTTP/3 ni ECH ; l'extraction d'apex utilise une liste de suffixes fréquents, pas la Public Suffix List complète ; les variables réseau de Snort sont statiques et ne sont pas recalculées lors d'un changement d'IP par DHCP.
- La récursion directe du profil `privacy` n'offre pas une anonymisation équivalente au profil `tor`.

## Annexe — Phase 3 : correction forensique et validation (2026-12-19)

Corrections du deuxième audit sur la branche `auditoria/integral-20261219` (base `8419caa`, version 2.2.10 inchangée). Aucun push, release ou déploiement n'a été fait ; les tests DNS, pare-feu, services, tâches et Snort utilisent des simulations avec des mocks et des répertoires temporaires.

### Défauts corrigés et preuves

- **P0 failsafe fail-closed** : applique et vérifie les règles et le DNS par profil (`tor`/`speed`/`censorship` : 7 règles de base ; `privacy` : 5 de base et 4 spécifiques avec les règles globales désactivées). Détecte les règles absentes, désactivées ou mal configurées (action, direction, protocole, port, adresses ou programme) et les recrée ; vérifie IPv4 et IPv6 ; renvoie succès, partiel ou échec (sortie 0/2/1) avec les alertes `FAILSAFE_RESTORE_PARTIAL` et `FAILSAFE_RESTORE_FAILED` ; exige une résolution réelle après le démarrage d'AdGuard et envoie les alertes hors du verrou. Corrige aussi l'analyse de `.env` avec CRLF.
- **P0 ACL de repair-system** : applique `/inheritance:r /grant:r` fichier et répertoire par fichier sans propager Users vers `config`, `data` et `logs` ; retire les ACE explicites de Users, Authenticated et Everyone ; vérifie l'héritage protégé et les SID autorisés et sort avec le code 1 en cas d'échec. `config`, `data` et `logs` sont réservés à SYSTEM et Administrateurs ; la racine et `scripts` gardent la lecture pour Users ; les nouveaux fichiers héritent de l'ACL restreinte.
- **P1 AI DNS Guard** : enregistre la quarantaine seulement après confirmation de `set_rules` par AdGuard ; les erreurs de persistance remontent avec `blockDomain` qui renvoie faux, un rollback des règles avec nouvelle tentative et une écriture atomique avec sauvegarde et rollback sous Windows. Valide les étiquettes RFC, les IP et la CLI de déblocage ; utilise la vraie Public Suffix List avec règles exactes, joker et exceptions ; et masque les domaines dans les logs sauf en mode `full`.
- **P1 Snort et intégrité** : résout l'installeur dans les layouts dépôt et déployé ; renvoie une erreur si setup échoue, si NSSM manque ou si le service `SnortIDS` est absent ou ne démarre pas ; exige le sidecar SHA-256 dans `verify_snort.ps1` ; ajoute la tâche `Snort_NetRefresh` toutes les 15 minutes et prend le mutex Snort et le verrou global pendant l'intégration.
- **P1 concurrence et dette P2** : mutex avec DACL explicite (SYSTEM et Administrateurs contrôle total ; LOCAL SERVICE Modify et Synchronize ; sans Users) ; mutations du watchdog, du pont, du port 53, des services et de `AdGuardHome.yaml` sous verrou ; cooldown GoodbyeDPI de 300 s ; le quoting curl transforme une barre en deux ; Decoy DNS par défaut entre 90 et 240 s ; PSL réelle téléchargée et variables réseau Snort recalculées.

### Couverture du verrou et limites résiduelles

- **Protégées par `Global\FortressStateLock`** : changements DNS et règles du failsafe, démarrage d'AdGuard et vérification de résolution réelle, démarrages, arrêts et redémarrages de services et tâches du watchdog, arbitrage du port 53, mise à jour de `bind_hosts`, arrêt des doublons, recréation de la tâche Guardian, écritures de watchdog-guard et mutations de `snort-health`, `snort-logrotate` et `setup-snort`. L'état des alertes utilise son propre mutex `Global\FortressAlertState` et Snort prend `Global\FortressSnortService` avant le verrou global.
- **Hors du verrou par conception** : l'envoi des alertes par Tor, ntfy ou Telegram a lieu après la libération du verrou ; les sondes de santé et d'audit sont en lecture seule ; le heartbeat et la rotation des logs n'en ont pas besoin ; le watchdog est unique via `Global\FortressWatchdog` ; AI DNS Guard et Decoy ne prennent pas le verrou global car ils utilisent l'API AdGuard et des fichiers atomiques ; `snort-notify` utilise son propre mutex `Global\FortressSnortNotify`.
### Annexe phase 4 — correction forensique après l'audit de e8a597b

- **Élevé corrigé** : `Snort_NetRefresh` est retiré dans `revert_snort.ps1` ; `setup-snort.ps1` sans repli `$PSCommandPath`, ACL restreinte sur `C:\Snort`, verrous avant lecture/comparaison, comparaison de `threshold.conf` et du GUID NPF, sidecar SHA-256 obligatoire.
- **Concurrence et secrets** : `.curlcfg` accorde `LOCAL SERVICE:M` ; mutex `Global\Fortress*` sans `BUILTIN\Users` ; `fortress-analyzer.ps1` et `apply-dns-profile.ps1` utilisent le verrou global ; failsafe sort 2 si le verrou échoue ; `alert-state.json` sous mutex et atomique ; `watchdog-guard.ps1` sans attente dans le verrou et avec sonde DNS réelle ; `snort-logrotate.ps1` libère le mutex dans `finally`.
- **ACL et intégrité** : `repair-system.ps1` restreint `AdGuardHome.yaml` et les journaux sensibles ; `protect-fortress.ps1` vérifie héritage/SIDs et sort 1 en cas d'échec.
- **AI DNS Guard** : exclut les noms Decoy `d[0-9a-f]{10}.` des heuristiques et de Gemini ; quarantaine corrompue récupérée depuis `.bak` ou erreur sans écrasement.
- **Autres** : IPv6 `::1/128` et `fe80::/10` dans `HOME_NET` ; `event_filter` pour SIDs 1000020–1000028, 1000030, 1000080 et 1000081 ; Telegram enregistre le canal local.
### Annexe phase 4b — correction forensique ciblée après l'audit de 1dba99e

- **A3 corrigé** : `C:\Snort` est SYSTEM/Administrateurs Full sur tout l'arbre ; `LOCAL SERVICE` reçoit seulement RX sur `bin`, `etc` et `snort-notify.ps1`, R sur `notify.env` et `alert.ids`, et Modify seulement sur `log\notify` et `state`. Jamais Modify sur `bin\snort.exe` ni sur les `.ps1` exécutés par SYSTEM. Chaque sous-dossier critique est vérifié avec héritage protégé.
- **A5 corrigé** : `fortress-analyzer.ps1` utilise son propre mutex `Global\FortressAnalyzer` (jamais celui du watchdog) puis `Global\FortressStateLock` ; `apply-dns-profile.ps1` copie le backup dans `try...finally`.
- **B4 corrigé** : `watchdog-guard.ps1` garde `-Verify` hors du verrou, mais ré-acquiert `Global\FortressStateLock` avant `-Restore` et les redémarrages et le libère dans `finally` ; s'il est occupé, la restauration est omise et journalisée.
- **B13 corrigé** : `isDecoyDomain` exige que le domaine parent appartienne au pool réel partagé avec `decoy_dns.js` (`DECOY_BASE_DOMAINS`/`isKnownDecoyBase`) ; un préfixe `d<10 hex>.` avec un domaine étranger n'est plus decoy.
- **B12 corrigé** : les règles SID 1000050, 1000051 et 1000081 excluent `127.0.0.1` et `::1` ; pas de faux positifs loopback IPv6.
- **Partiels durcis** : `Assert-SnortScriptNotUserWritable` vérifie le parent, `ChangePermissions`/`TakeOwnership` et rejette les SID autres que SYSTEM/Admins ; `Write-FortressTextAtomic` utilise un backup `.bak-` transactionnel ; `setup-snort.ps1` s'arrête si `fortress-health.ps1` ou les verrous manquent ; `revert_snort.ps1` respecte `$env:FORTRESS_DIR`.
- **Tests** : les nouveaux tests de comportement (A3, A1, A5, B4, B12, B13) sont dans `npm test`. Les simulations nécessitant Administrateur (`health_simulation.ps1`, `acl_simulation.ps1`, ACL réelle Snort) ne sont PAS dans `npm test` : utilisez `npm run test:admin` en shell élevée. `npm test` doit passer en shell standard non élevée ; `npm run test:all` exécute les deux.
- **Limites** : la PSL ignore les règles `*` internes, recherche en O(N) et ne s'auto-actualise pas ; Snort 2.9 n'inspecte pas HTTP/3 ni ECH ; validation statique et simulée, non réelle.
- **Limites résiduelles** : Snort 2.9 n'inspecte pas HTTP/3 ni ECH ; `Snort_NetRefresh` s'exécute toutes les 15 minutes, donc un changement DHCP peut attendre cet intervalle ; le profil `privacy` n'offre pas l'anonymat de Tor ; les tests dynamiques restent des simulations et aucun DNS, pare-feu, service ou tâche réel n'a été modifié ; la PSL est un instantané téléchargé à actualiser ; si AdGuard est indisponible pendant un rollback des règles d'AI DNS Guard, un risque résiduel est journalisé. Ces notes actualisent les limites de la section précédente sur la PSL manuelle et les variables réseau statiques.

### Annexe Phase 4c — correction de C1 et C2 révélés par le déploiement de 4075f12

- **C1 corrigé** : `protect-fortress.ps1` construit `$grantArgs` avec chaque autorisation `icacls` entre parenthèses ; le tableau contient des SID séparés au lieu d'un argument concaténé. Si `icacls` renvoie un code différent de 0, l'erreur est levée et le script se termine avec le code 1.
- **C2 corrigé** : `setup-snort.ps1` compare les chemins résolus de source et de destination de `revert_snort.ps1` ; s'ils sont identiques, il écrit un message `Write-Verbose` et ignore la copie au lieu d'échouer.
- **Tests** : `npm test` inclut des tests de comportement C1 (autorisations séparées et échec si `icacls` différent de 0) et C2 (source égale à destination sans erreur) ; les tests utilisent des répertoires temporaires et ne modifient pas l'hôte.

### Annexe Phase 4d — autocopie de watchdog.ps1 et propagation du code de sortie de protect-fortress

- **C1b corrigé** : `setup-snort.ps1` copie `watchdog.ps1` avec `Copy-SnortRevertIfNeeded` et le nouveau paramètre `FileName` ; si la source et la destination sont identiques, il écrit `Write-Verbose` et ignore la copie au lieu d'échouer.
- **C3 corrigé** : `install_fortress.ps1` vérifie `$LASTEXITCODE` après `protect-fortress.ps1` ; en cas d'échec, il affiche l'erreur avec le code et se termine avec ce code sans imprimer le message vert.
- **Tests** : nouveau fixture `tests/fixtures/fase4d_c1b.ps1` (source égale à destination sans erreur et copie lorsqu'elles diffèrent) et deux nouveaux tests dans `tests/guard.test.js`.

### Annexe Phase 4e — harden-env-acl sans Modify pour le propriétaire et propagation de son code de sortie

- **C1 corrigé** : `harden-env-acl.ps1` ne donne plus `Modify` au propriétaire sur `.env` ; il retire l'ACE existant du propriétaire avec `/remove:g` s'il est présent et ne laisse que SYSTEM et Administrateurs avec le contrôle total. Vérifie `$LASTEXITCODE` après chaque `icacls` et sort avec le code 1 en cas d'échec.
- **Propagation corrigée** : `install_fortress.ps1` vérifie `$LASTEXITCODE` après `harden-env-acl.ps1` ; en cas d'échec, il affiche l'erreur avec le code et se termine avec ce code sans imprimer le message vert.
- **Tests** : nouveau fixture `tests/fixtures/fase4e_c1.ps1` (fichier temporaire avec l'ACE de l'utilisateur courant, exécute le vrai script et vérifie la disparition de l'ACE) et deux nouveaux tests dans `tests/guard.test.js`.

### Annexe Phase 4f — les avertissements de test_fortress ne sont pas des échecs et propagation de l'exit dans install_fortress

- **test_fortress.ps1 corrigé** : il sépare les compteurs `$failCount` et `$warnings` ; les avertissements informatifs ne comptent plus comme échec. Le script sort avec le code 0 s'il n'y a pas d'échecs réels même avec des avertissements, et avec le code 1 seulement si `$failCount -gt 0`. Les tests en échec ou en erreur incrémentent `$failCount`.
- **install_fortress.ps1 corrigé** : il vérifie `$LASTEXITCODE` après `test_fortress.ps1` à l'étape `[6/6]` ; avec exit 1, il affiche l'erreur en rouge et se termine avec le code 1, avec d'autres codes non nuls il propage le code, et avec exit 0 il continue. Il ajoute un `exit 0` explicite à la fin pour qu'une installation sans échecs réels réussisse.
- **Tests** : deux nouveaux tests statiques dans `tests/guard.test.js` vérifient la séparation fail/warn et le code de sortie basé sur `$failCount`, ainsi que la vérification de `$LASTEXITCODE` et le `exit 0` final de `install_fortress.ps1`.

### Annexe Phase 4g — Assert-SnortScriptNotUserWritable accepte RX et rejette seulement l'écriture

- **C1 corrigé** : dans `fortress-health.ps1`, le contrôle du fichier feuille de `Assert-SnortScriptNotUserWritable` distingue désormais lecture et écriture ; il rejette les SID non privilégiés seulement s'ils ont des bits d'écriture (`Write`, `Delete`, `DeleteSubdirectoriesAndFiles`, `ChangePermissions`, `TakeOwnership`, et par composition `Modify`/`FullControl`). Il autorise `Read`/`ReadAndExecute` et s'aligne sur le contrôle du répertoire parent.
- **Motif** : `C:\AdGuardHome\setup-snort.ps1` (racine) possède `Users:RX` par conception de `protect-fortress.ps1` ; l'ancien contrôle le rejetait et provoquait l'échec de `setup-snort.ps1` dans 6a-redeploy #3.
- **Tests** : nouveau fixture `tests/fixtures/fase4g_a1.ps1` (A : RX accepté, B : M rejeté, C : sans Users accepté, avec `icacls` réel sur fichier temporaire) et deux nouveaux tests dans `tests/guard.test.js`. Le fixture `fase4b_a1.ps1` a été mis à jour car son assertion `Users:Read` sur la feuille reflétait l'ancien comportement (bug) ; le nouveau comportement valide RX accepté et M rejeté, complété par `fase4g_a1.ps1`.

### Annexe Phase 4h — harden-env-acl par SID privilégié et redémarrage de Snort_Notify_Watcher

- **C1 corrigé** : `harden-env-acl.ps1` remplace le bloc `/remove:g $owner` par une vérification des SID autorisés (`S-1-5-18`, `S-1-5-32-544`) et le retrait des ACE non privilégiés avec `/remove:g` par SID. Motif : dans un shell élevé, `$owner` est `BUILTIN\Administrateurs` et `/remove:g` supprimait l'ACE nouvellement accordé et laissait l'ACE de `jpsca` intact.
- **setup-snort.ps1 corrigé** : après avoir déployé `snort-notify.ps1`, si `Snort_Notify_Watcher` est en cours d'exécution, il l'arrête puis le redémarre. Motif : `MultipleInstances=IgnoreNew` empêchait un redeploy de charger le script mis à jour.
- **Tests** : deux nouveaux tests statiques dans `tests/guard.test.js` vérifient le bloc par SID sans `/remove:g $owner` et le redémarrage de `Snort_Notify_Watcher`. L'assertion obsolète du test de la Phase 4e a été mise à jour pour refléter le nouveau comportement.

### Annexe Phase 4i — snort-notify sans icacls sur state en tant que LOCAL SERVICE

- **C1 corrigé** : `snort-notify.ps1` n'applique plus `icacls` dans `Initialize-NotifyQueue` sur `C:\Snort\state` et `notify-queue.json` ; LOCAL SERVICE n'a pas WRITE_DAC sur ces chemins préexistants de SYSTEM/Administrateurs et le processus sortait avec le code 1 au démarrage. La fonction crée seulement un `notify-queue.json` vide s'il manque ; l'ACL de `state` est maintenue par `Set-FortressSnortAcl` dans `setup-snort.ps1`.
- **Démarrage avec journal** : la première ligne de journal (`Watcher snort-notify iniciado...`) est écrite avant `Initialize-NotifyQueue`, et l'appel est dans `try/catch` qui journalise `Write-NotifyLog 'WARN'` en cas d'échec, sans terminer le processus.
- **A2 intact** : `icacls` sur le `.curlcfg` temporaire est conservé avec `*S-1-5-19:M`.
- **Tests** : deux nouveaux tests statiques dans `tests/guard.test.js` vérifient que `Initialize-NotifyQueue` n'applique pas `icacls`, le `.curlcfg` avec LOCAL SERVICE:M et le journal avant l'initialisation de la file.

### Annexe Phase 4j — P0/P1/P2 d'audit, watcher Snort déployable et documentation

- **P0 corrigés (F-02, F-03, F-04)** : `snort-logrotate.ps1` réapplique l'ACL restreinte à `alert.ids` après chaque rotation (SYSTEM/Administrateurs Full ; LOCAL SERVICE lecture seule) ; `fortress-health.ps1` inclut `fortress-health.ps1` dans le plan et la vérification d'ACL avec LOCAL SERVICE:RX ; `Save-NotifyQueue` utilise un temporaire unique avec GUID, ACL Modify (`*S-1-5-19:M`, sans FullControl), vérifie `$LASTEXITCODE` et remplace atomiquement en supprimant le temporaire en cas d'erreur.
- **P1 corrigés (F-05, F-06, F-07, F-08, F-10, F-11)** : la CI exécute `npm test` et retire les exclusions Snort obsolètes ; PSScriptAnalyzer reste à 0 règle bloquante (renommage de `$Profile` dans `failsafe_simulation.ps1` et suppression justifiée de `PSReviewUnusedParameter` pour les paramètres utilisés dans des fonctions et des mocks) ; `rotate-upstream.ps1` est sérialisé avec `Global\FortressStateLock` et sort avec le code 2 si le verrou échoue ; `setup-snort.ps1` applique l'ACL avant de démarrer `Snort_Notify_Watcher`, couvre les états Ready et Running avec vérification à 5 s et 30 s, ajoute un déclencheur périodique de 5 minutes, l'écriture atomique de `snort.conf`, `local.rules` et `threshold.conf`, et vérifie `$LASTEXITCODE` dans `-RotateTopic` et `integrity-check -Create` ; `snort-health.ps1` surveille l'état, `LastTaskResult` et `Snort_NetRefresh` ; `watchdog.ps1` filtre par nom de processus, limite les relances avec alerte après le plafond et dérive les chemins Snort depuis la configuration ; `test_fortress.ps1` ajoute le contrôle 29 de Snort en AVERTISSEMENT optionnel ; `$LASTEXITCODE` est vérifié dans `setup-unbound.ps1`, `protect-fortress.ps1`, `protect-env-secrets.ps1` et `install_fortress.ps1`.
- **P2 corrigés (F-12, F-13, F-14, F-15, F-17, F-18)** : les 12 fichiers `AUDITORIA` documentent que `-SkipEnvAcl` existe ; `snort-notify.ps1` ajoute le type d'`InnerException` sans secrets, équilibre `suppressedBySid` lors de la mise en file et documente `SNORT_NTFY_STRICT_TOR` ; `decoy_dns.js` ne compte pas `ENOTFOUND`/`ENODATA` comme échecs consécutifs ; `uninstall_fortress.ps1` retire les quatre tâches Snort ; `dns-probe.js` et `ai_dns_guard.js` utilisent un RNG cryptographique.
- **Reporté à 4k** : F-10 (backoff exponentiel complet de la relance du watcher, en gardant la base de 180 s et le plafond de 3 tentatives), F-16 (IPv6 DoH dans nftables), F-19, F-20, F-23, F-24, F-25, F-26, F-27 et F-28 (merge, version, push et release).
- **Tests** : `tests/guard.test.js` étend la suite avec des tests statiques et comportementaux pour F-02..F-18 ; `npm test` (109 tests), `lint:ps`, `PSScriptAnalyzer` sans règles bloquantes et les validateurs de configuration, liens, version, i18n et Markdown passent.

### Annexe Phase 4k — correction complète avant release

- **Bloquants (F-29, F-30, F-31)** : `snort-health.ps1` ignore `2147946720` (`0x800710E0`) uniquement si `Snort_Notify_Watcher` est `Running` ; `verify_snort.ps1` est déployé par `install_fortress.ps1` et `setup-snort.ps1` ; `uninstall_fortress.ps1` entre dans `$scriptsToCopy` et sort des exclusions CI, avec `install_fortress.ps1` justifié.
- **Importants (F-16, F-32, F-34, F-10, F-19)** : nftables bloque le DoH IPv6 sur 443/TCP et UDP ; PSSA retire l'exclusion `PSAvoidUsingInvokeExpression` ; `rotate-upstream.ps1` avertit s'il ne peut pas écrire l'état ; `watchdog.ps1` applique un backoff exponentiel 180/360/720 s plafonné à 3 tentatives ; tests de comportement dans `tests/fixtures/fase4k_behavior.ps1`.
- **Docs (F-35, F-33, F-20)** : 109 tests réels, README avec 56 règles et 29/29, et corrections de traduction dans les notes de version.
- **Reporté** : F-25, F-26, F-28 et résidus F-36 (et validation dynamique non exécutée).

### Annexe Phase 4l — corrections de sécurité et d'intégrité v2.3.1 (branche fix/v2.3.1-fase4l)

- **Sécurité et intégrité (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24)**: `decoy_dns.js` sans effet de bord à l'import ; `-RefreshNetwork` de Snort fermé et validé avec `snort.exe -T` ; priorité `$PSScriptRoot` et mode autonome ; `snort-health.ps1` avec dates ISO-8601 UTC et tableaux JSON 0/1/plusieurs en PowerShell 5.1 ; rollback de `revert_snort.ps1` sans manifest incohérent ; règle UDP 5350 ; sauvegardes ACL vérifiables ; secrets sans copies `.env` en clair et avec aller-retour DPAPI ; analyseur `.env` sûr ; DPAPI fail-closed (sortie 4/5) et profils tor/speed/censorship/privacy ; domaines normalisés et verdict exact `MALICIOUS` ; SHA-256 obligatoire pour Unbound ; chemins et erreurs dans `instalar-todo.ps1` ; obfs4 sans caractères de contrôle ; StateLock dans `fortress-doctor.ps1 -Fix` ; manifest AdGuard Home mis à jour uniquement pour `AdGuardHome.exe` après vérification de l'origine, du SHA-256, d'Authenticode, du signataire, de la version et de la copie, avec sauvegarde et rollback ; nftables avec UID non root, transaction unique, `nft --check` et `trap EXIT`.
- **Concurrence et IPv6 (A-13, A-14, A-15)**: mutex partagé avec DACL explicite, propriété par thread, réentrance contrôlée et double libération inoffensive ; détection IPv6 avec les états `Disabled`, `EnabledNoConnectivity`, `Operational`, `Partial` et `Unknown`, valeurs `0`, `0x20`, `255`, `-1`, `0xFFFFFFFF`, `null` et erreur de lecture ; `::1` uniquement si AdGuard écoute et résout le DNS local en IPv6.
- **Tests et CI (B-01, D-01/D-02)**: repli `FORTRESS_DIR` dans `test_fortress.ps1` ; job CI `windows` avec PowerShell 5.1, contrôle de syntaxe, collisions de paramètres, PSScriptAnalyzer et tests ; fixtures `fase4l_*.ps1` ; 124 tests.
- **Validation et périmètre**: `npm test` (124/124), `npm run test:admin`, `npm run lint:ps` (66 fichiers `.ps1` avec BOM UTF-8), syntaxe JavaScript et Bash, `validate:config`, `check:version`, `check:i18n`, `check:md`, `check:links` et `git diff --check` au vert. Modifications non validées sur la branche, sans toucher à l'hôte de production, sans déploiement ni publication. Différé à v2.3.2 : A-08 complet, B-02, A-25, A-26, migration Docker/Snort, nettoyage des sauvegardes et anciens fichiers, nettoyage massif des `catch {}`, retraduction massive et refactorisations générales.
