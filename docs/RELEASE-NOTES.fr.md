# Forteresse DNS - notes de version

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Ce fichier alimente le corps de la version (`body_path` à
> `.github/workflows/release.yml`). **reste sans numéro de version**: et
> workflow calcule `# Fortaleza DNS <tag>` et le met plus tôt, donc une version
> new n'hérite jamais le numéro du précédent.

Base `2.2.2` → `2.3.0` évoluée en **`3.0.0`** vers une plateforme unifiée de **Confidentialité DNS, Contournement Anti-Censure, IA/XDR 100 % Local et NIDS Périmétrique** : `INSTALAR-TODO.cmd` télécharge AdGuard Home, Tor et GoodbyeDPI avec vérification SHA-256 + Authenticode, configure le panneau par API sans exposer de mots de passe en CLI et intègre Snort IDS (76 règles) ainsi que Fortress XDR Local v4.5.2.

## 3.0.0 — Forteresse DNS + Fortress XDR Local v4.5.2 + Snort 76 règles + CI CodeQL v4

- **Fortress XDR Local v4.5.2 (`fortress-xdr/`) :** moteur XDR loopback (`127.0.0.1:18443`, Bearer 256 bits) avec 4 modèles ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`), vérification SHA-256 fail-closed, 400 règles Sigma, YARA paresseux (TTL 120 s), lecteur **Sysmon natif `wevtapi.dll`**, **JA4 en streaming (`tshark`)**, détecteur **DNS Bypass** (Sysmon 3 vs 22 + cache `Dnscache`), **Memscan RWX** HVCI, **Graphe Temporel** anti-FP et **LLM 8B à la demande** (`Foundation-Sec-8B` + Avocat du Diable) avec nettoyage d'orphelins et **0 MiB de VRAM au repos**.
- **AI DNS Sentinel (`scripts/ai_dns_*.js`) :** 18 signaux locaux (`ai_dns_features.js`), baseline (`ai_dns_baseline.js`), allowlist (`ai_dns_feedback.js`), triage (`ai-fortress-triage.ps1`) et passerelle vers Fortress XDR avec confidentialité HMAC par défaut.
- **Snort IDS étendu à 76 règles (`SID 1000001`–`1000133`) :** +20 règles ASCII validées avec `snort -T` (contournement DoH TCP/UDP/SNI, tunneling DNS, fuite `.onion`, C2 Cobalt Strike/Sliver/IRC, mouvement latéral WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI et rafales NTP) avec filtres `event_filter` dans `threshold.append`.
- **Durcissement ACL et résilience :** purge des SID explicites résiduels (`S-1-5-21-...`) dans `Grant-Acl` et `Set-FortressPathAcl`, Watchdog v3.1 gradué et rotation réactive dans `doh-tor-bridge.js`.
- **Qualité, CI et documentation :** **174 tests** (`140` guard + `11` IA + `3` admin + `20` XDR pytest), CI 7/7 sous Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, documentation renouvelée en 12 langues, Wiki v3.0.0 complet et **28 Issues RFC (`#6`–`#33`)** réparties en 5 Milestones (`v3.1` → `v5.0`).

## 2.3.0 — audit intégral 3–4k : version consolidée

- **Résumé** : la version 2.3.0 réunit les phases 3, 4 et 4b–4k de l'audit intégral (plus de 12 commits) et publie les correctifs F-01..F-31 : confidentialité fail-closed, permissions par portées, concurrence avec verrous globaux, Snort durci, DoH IPv6 dans nftables, déploiement vérifié et documentation en 12 langues.
- **Bugs corrigés (groupés)** : sécurité et confidentialité (aucun repli silencieux, validation HTTP 2xx, assainissement et isolation SOCKS) ; failsafe et verrous (fail-closed, mutex globaux, watchdog et analyseur séparés) ; ACL et déploiement (ACL stricte, `$LASTEXITCODE`, `verify_snort.ps1` et `uninstall_fortress.ps1` copiés par `install_fortress.ps1` et `setup-snort.ps1`) ; Snort (threshold, mutex, règles affinées et faux `2147946720` ignoré uniquement avec le watcher actif) ; qualité (CI, PSSA à 0 bloquant, i18n anti-stub et validateurs).
- **Changements de comportement** : failsafe fail-closed par défaut (`FAILSAFE_ALLOW_FAILOPEN=1` pour l'urgence) ; ACL de `C:\Snort` par portées ; verrous `Global\` sans `Users` ; `nftables-fortress.sh` bloque DoH IPv6 sur 443 TCP/UDP ; le déploiement installe `verify_snort.ps1` et `uninstall_fortress.ps1` ; PSScriptAnalyzer sans bloquant.
- **Notes de mise à jour** : l'hôte conserve la version 2.2.10 de `integrity-check.ps1` et des scripts déployés ; le prochain déploiement synchronise la 2.3.0 et régénère le manifeste. Nouveaux fichiers : `config/public_suffix_list.dat` et `verify_snort.ps1` déployé. Restent différés F-25 (digests Docker), F-26 (risques inhérents), F-36 (nettoyage) et 4k-mini-3 (4 observations mineures).

## 2.2.10 - clôture d'une vérification: Mot de passe du panneau, ACL temporaire et traductions complètes

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` écrit déjà le mot de passe réel (`$panelSecret`), efface la mémoire et n'écrit qu'après un `icacls` vérifié Si l'ACL échoue, efface le fichier et avorte.
- **`snort-notify.ps1`**: `.curlcfg` ACL avec des SID réels (`S-1-5-32-544` au lieu de `S-1-5-32-519` inexistant), créé vide, blindé et vérifié avec `$LASTEXITCODE` avant d'écrire des références `notify.env` ainsi.
- **`lint:ps`**: exclut `.git`, `node_modules` et `dist` CI aligne l'analyseur, BOM et PSSA avec le même filtre.
- **`test_fortress.ps1`**: pause finale avec exécutions interactives et paramètre `-Pause`.
- **i18N réel**: `check-i18n.py` bloque les résumés et exige la parité des sections, de la longueur et de la version. 12 familles entièrement traduites en 12 langues et le Wiki complet en 12 langues.
- **Opération**: Hashes SHA-256 100% identique entre re et `C:\Snort` (`.gitattributes`-set EOL CRLF) Rejeté et documenté `C:\Snort` `VER_SNORT.exe` `AdGuardHome.exe` v1.0.2 signé documenté contre pin v1.0.0 Manifeste reconstitué.

## 2.2.10 - vérification complète: Confidentialité fermée, installateur vérifié et 12 langues

- **Snort avis échoué - fermé**: avec Tor actif il n'y a pas de repli silencieux sur `https-direct` Juste avec `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. Réessayer avec `--max-time 8`, les chaussettes rotatives, 60's cooldown et `[WARN]` toujours dessiné.
- **Controlled** installateur: SHA-256 set pour AdGuard Home v1.0.0, Tor 16.0.4 et GoodbyeDPI 0.2.2 Obligatoire Authenticode de `AdGuardHome.exe` signataire Défaut fatal avec code 1.
- **Secrets en dehors du** CLI: mots de passe de fichiers électroniques avec ACL exclusive et détruite à `finally` ACL immédiatement restrictive à `PANEL-CREDENCIALES.txt` et `.env`.
- **Défaut de tolérance**: Sonde réelle UDP DNS avec 6,5 s de délai, réattestations et contrôle de service / SOCKS avant d'ouvrir les règles anti-évasion.
- **Snort unifié**: 55 règles d'écoute, NSSM et `snort-notify.log` log rotation, mutex watch dog / `Snort_Health`, `verify_snort.ps1` et `snort-manager.ps1` alignés sur `snort-fortress` v1.1.0.
- **Qualité:** CI avec BOM universel, blocage PSSA, vérification de version, liens et familles de documents i18N 21 en 12 langues et Wiki mis à jour.

## 2.2.9 - `test_fortress.ps1` s'élève et cesse de donner de fausses erreurs

- **Essai d'élévation automatique (`scripts/test_fortress.ps1`)**: si exécuté sans la permission d'un administrateur, vérifiez le rôle (`WindowsPrincipal.IsInRole`) et relancez-le dans une fenêtre surélevée avec UAC (`Start-Process -Verb RunAs`, `-NoExit` pour préserver la sortie). Si le CAU est annulé, indiquez en utilisant `COMPROBAR.cmd` ou PowerShell comme administrateur. Avant, l'ACL de `C:\AdGuardHome` avait provoqué "Accès refusé" et de faux défauts aux contrôles 14, 16, 20, 21 et 23 (21 / 28), même si l'équipement était correct.
- **Vérifiez 16** plus sûr: utiliser `$env:FORTRESS_DIR` (par défaut `C:\AdGuardHome`) et `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` pour éviter l'avortement par autorisation.
- **Vérification et changement:** a trouvé H8 à `AUDITORIA.md` / `AUDITORIA.en.md` et une correction documentée à `CHANGELOG.md` / `CHANGELOG.en.md`.
- **Vérifier**: `test_fortress.ps1`**28 / 28**haute, `integrity-check.ps1 -Verify`**49** inchangé et des copies de collecteur et de base régénérées avec `integrity-check.ps1 -Create` CI et CodeQL en vert.

## 2.2.8 - Snort plus fort et gestionnaire complet

- **55 règles locales (`config/local.rules`, `extras/snort/local.rules`)**: 23 nouvelles règles (`SID 1000090` – `1000112`) pour la force brute SSH / RDP, analyse et inondation ICMP, accès à distance depuis l'extérieur du LAN, Telnet / FTP / SMB / RDP / VNC / SSDP vers Internet, ports backdoor / C2 (`1337, 4444, 4445, 6667, 31337`), grande infiltration ICMP, utilisateurs-agents (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) et téléchargements `.exe` / `.ps1` / `.bat` par HTTP.
- **moins faked Positif**: `HOME_NET` comprend l'arrêt local multicast `224.0.0.0/4` et LAN SSDP / UPnP (`239.255.255.250:1900`) marquant `1000100`. Nouveaux filtres `event_filter` pour tous les DI.
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: Menu 12 options (état, alertes, règles et recherche par SID, configuration, vérification, service, rotation, notifications ntfy, intégrité, rapport complet, tâches et aide détaillée) et mode direct `-Opcion N`.

## 2.2.7 - Surveillance des snorts avec les règles Rev 3

- **`verify_snort.ps1`**: Tester le RDP sur `$LOCAL_IP:3389` à Loopback (`SID 1000040`), envoyer `Host: wpad` pour `SID 1000071` et vérifier `SID 1000072` (`/wpad.dat` à `http_uri`).
- **Règles unifiées (`config/local.rules`, `extras/snort/local.rules`)**: 32 Rev 3 règles à l'ASCII avec `$GATEWAY_IP` au lieu de l'IP du routeur fixe.

## 2.2.6 − DNS sans coupure lorsque le couple échoue

- **Échec avec la sonde DNS réelle (`scripts/failsafe-dns.ps1`)**: vérifier que AdGuard Home n'ouvre pas seulement le port 53 mais résout également les noms réels (UDP 53 à `127.0.0.1`). Si répondu mais n'a pas résolu (DoH / Tor pont), le mode d'urgence activé avec DNS public (`1.1.1.1` / `1.0.0.1`) et les règles anti-démarrage désactivés. Retraite seule à `127.0.0.1` et réactive les règles.
- **Watchdog Restarts Tor si sa sortie échoue (`scripts/watchdog.ps1`)**: après 2 audits suivis avec la sortie de Tor Fall (même si le port 9050 reste ouvert), réinitialisez le service `tor` avec une attente de 5 minutes entre les redémarrages.

## 2.2.5 - Installation dans une étape pour les débutants

- **Un simple double clic (`INSTALAR-TODO.cmd`, `scripts/instalar-todo.ps1`)**: Un lanceur avec UAC exécute 8 étapes, télécharger AdGuard Home, Tor Expert Bundy et GoodbyeDPI à partir de ses pages officielles, appliquer la forteresse, installer les services et vérifier le résultat. Snort est facultative et elle se demande à la fin. Si vous manquez, montrez le guide et ne manquez pas.
- **Composants et références automatiques (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: téléchargement et extraction de composants (`-SoloLista`, `-Force`) et création utilisateur et mot de passe de panneau par `/control/install/configure`, sans navigateur.
- **Mot de passe en dehors des journaux**: `instalar-todo.log` ne contient plus le mot de passe du panneau. Il ne reste qu'à `C:\AdGuardHome\PANEL-CREDENCIALES.txt` et `config\.env`.
- **`LEEME-PRIMERO.txt`** avec 4 étapes d'installation et `scripts/instalar-snort-opcional.ps1` avec `extras/snort/`.

## 2.2.4 - Snort 2.9.x IDS Win64 natif de Windows 11

- **Déploiement et règles paramètres (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: détection passive à NIC physique via Npcap coexistant avec `WinDivert` (GoodbyeDPI) avec 27 règles (`SID 1000001` – `1000081`) pour les domaines surveillés, ICMP, Nmap (SYN / FIN / XMas / NULL / Payload), SSH / RDP, DNS / DoT, mDNS / LLMNR / NBT-NS et WPAD.
- **Persistance, notifications et fonctionnement (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: NSSM `SnortIDS` service, `ntfy` informations avec chiffrement DPAPI utilisant Tor SOCKS5 avec *taux limite* et la désinfection IP, la rotation `alert.ids`, 1-cliquez suite et la réversion complète.

## 2.2.3 - Tâche AdGuard Home v1.0.0 vérifiée et sans faux préavis

- **Bootstrap officiel AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: télécharger ou mettre à jour automatiquement `AdGuardHome.exe` sur `v1.0.0` en vérifiant son SHA-256 officiel (avec retour en arrière et `--check-config` sans toucher `AdGuardHome.yaml` et `.env`) et mettre à jour l'image Docker sur `adguard/adguardhome:v1.0.0`.
- **Vérification 14 (`AdGuardHome_Fortress_Failsafe`) Correction**: ajoute le déclencheur `-AtStartup` + `-RepetitionDuration`, allume la première fois pendant l'installation et gère `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) à `scripts/test_fortress.ps1` pour atteindre `28/28` lors de la première installation.

## 2.2.2 - Correction globale des bogues et feuille de route 5.0.0

- **Profil `privacy` opération pare-feu sans conflit**: Configuration automatique du profil dans Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) et prise en charge de `--unbound-uid` dans Linux (`nftables-fortress.sh`).
- **AdGuard / Unbound / Tor /**Blaze: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, `private-address:` anti-relaling et `deny-any: yes` règles à Unbound, `NumEntryGuards 1` et `MaxCircuitDirtiness 600` à Tor et les politiques anti-DoH / WebRTC pour**Brave** avec Chrome / Edge / Firefox.
- **Sentinel AI et** Voir: `data/checked_domains.json` maintient les hachages HMAC avec 24 heures TTL (avec des domaines clairs), quarantaine temporaire (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), nouvelle `scripts/audit-filter-lists.ps1` et `decoy_dns.js` avec `crypto.randomInt`.
- **Lanceurs et Docker**: Rejeté la recherche d'aveugles `PATH` par des conteneurs de pichet `.cmd` / `.vbs` avec `USER tor`, `cap_drop: ALL`, `read_only`, `no-new-privileges` et `adguard/adguardhome:v0.107.80`.
- **Documentation et feuille de route**: Unified Spanish `SECURITY.md`, `.gitattributes`, le Wiki de GitHub sans `ipnathlp.dll.disabled` et le nouveau [ROADMAP-5.0.0.md](ROADMAP-5.0.0.fr.md) pour remplacer les anciennes feuilles de route.

## 2.2.1 - Revêtement cryptographique, DoH / Tor vie privée et chaîne d'approvisionnement

- Pont **DoH / Tor (`scripts/doh-tor-bridge.js`)**: Sans en-tête `User-Agent`,
*EDNS0 pavage* en blocs de 128 octets (`--padding-block`, RFC 8467) et
RFC 1929 rotation périodique (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- * * `ControlPort 9051` protégé (`config/torrc.template`, `tor-bridges.ps1`,
`watchdog.ps1`) * *: `CookieAuthentication 1` par défaut avec support
Cookie automatique / mot de passe en utilisant `Get-FortressTorAuthCommand`.
- * * Blocage anti-dépassement DoQ / IPS DoH (`install_fortress.ps1`,
`failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`,
`uninstall_fortress.ps1`, `nftables-fortress.sh`) * *: `853/UDP` et
`443` TCP / UDP directement à la résolution publique connue DoH.
- * * Les secrets `.env` avec DPAPI (`scripts/protect-env-secrets.ps1`) et Gemini via
Tor (`scripts/ai_dns_guard.js`) * *: Protection contre le repos avec `DPAPI:<base64>`
(`LocalMachine`) et `AI_USE_TOR=1` *n'ont pas fermé* pour les appels de l'API Gemini.
- **Intégrité Authenticode (`scripts/integrity-check.ps1`) et chaîne d'approvisionnement CI**:
collecteur SHA-256 étendu aux binaires critiques avec contrôle
Authenticode, GitHub Actions défini par SHA immuable, **CodeQL** analyse,
**SLSA Provenance** atstation dans les rejets et sirène validateur dans CI.
- Suite **avec 28 vérifications**: ajoute le contrôle 28 (`ControlPort` authentifié et
Règles `DOQ_853` / `DOH_IPs`).

## 2.2.0 - Liens réseau et tor

- **Puente Tor assisté (`scripts/tor-bridges.ps1`)**: botstrap lecture
par `ControlPort 9051` (`-EnsureControl`) et par persistance de `firstFailureAt`
en appliquant `snowflake` ou `obfs4` en validant plus tôt avec `tor.exe --verify-config` et
avec Reversion `-Undo`.
- **Retraite en amont (`scripts/rotate-upstream.ps1`)** vérifiée: opt-in
(`UPSTREAM_ROTATION=1`, tâche quotidienne `AdGuardHome_Fortress_UpstreamRotate` à
04: 00), DNSSEC (`AD`), invariants YAML stricts, `--check-config`
et retour automatique au port 53.
- **Opt-in extérieur (`scripts/fortress-alerts.ps1`)**: `ntfy`
(`https://` ou loopback) et Télégramme (TLS 1.2 +) seulement équipement / niveau / code / heure
UTC sans requête et données de refroidissement `ALERT_MIN_INTERVAL`.
- **AntiLinux (`scripts/linux/nftables-fortress.sh`) Fuite**: Tableau
Forteresse ` por UID numérico de Tor (` --tor-uid N `), ` --à sec ` y ` --check '.
- Suite **avec 27 vérifications**: ajoute 24-27 vérifications (`privacy`, alertes d'opt-in,
bridge / sortie Tor et rotation non à la dérive).

## Plaque 2.1.0 - Le courriel sort du serveur DNS

- **Canal postal de retraite:** sont supprimés `alert-email.ps1`, configuration
Messages SMTP et `.eml`. Le courrier est une question distincte. L'analyseur
enregistrer ses alertes à `data/analyzer-events.jsonl` et `analyzer.log`.
- **Analyseur:** disparaît `-NoEmail` et
Le statut JSON est toujours le même.
- **Suite:** reste à 23 vérifications.

## Parchemin 2.0.6 - analyseur et courrier privé

- **Analyseur en temps réel:** tâche `AdGuardHome_Fortress_Analyzer` chaque
statut `data/analyzer-state.json` minute, événements `data/analyzer-events.jsonl`
et log `analyzer.log`. Services de réforme, DNS, pare-feu et en amont Reboot
AdGuard après deux dysfonctionnements et laisse la trace de chaque réparation.
- En option Pont **5336:** n'est nécessaire que si YAML le déclare. Le profil
actuellement en utilisant Tor DNSPort `127.0.0.1:5350` Un pont historique cassé ne bloque plus
Veille et contrôle 23.
- **Courrier privé:** SMTP TLS avec DPAPI et `.eml` local avec ACL
Privé. `config/alert-email.json` est hors Git sans serveur SMTP,
L'expéditeur et le destinataire n'ont pas de livraison externe, seulement un message local. Je ne sais pas.
ne comprend aucun crédit ou compte dans le forfait.
- **Suite:** reste 23 vérifications. Les 23 acceptent 5350 ou le pont
Selon l'installation en amont.

## Plaque 2.0.5 - vérification et fermeture

La suite complète est retournée à **23 / 23** sous Windows 11. Le rythme cardiaque a été corrigé
et ACL de chien de garde, accès au manifeste, netBIOS exceptionnel et tests
Qu'ils pourraient donner faussement positif. Toutes les preuves sont à
[`docs/VERIFICACION-2026-11-28.md`](VERIFICACION-2026-11-28.fr.md).

- **DNS final:** `127.0.0.1`. DHCP a été testé avec des règles anti-évasion ouvertes et
Le routeur `192.168.0.1` a rejeté les consultations. Défaut de sécurité maintient `127.0.0.1`
pour ne pas briser Internet.
- Scripts de **: Les patchs** à usage unique ont été regroupés en
`repair-system.ps1` `test-dhcp-mode.ps1` reste comme un diagnostic avec
restauration automatique.
- **Essais:** Suite Reforms Sorties 1 avec toute faille ou avertissement t
resserrer les contrôles des liaisons externes, sortie Tor, Défectuosité activée,
et manifeste.

## La chose la plus importante

- **propre récurseur (Unbound)**: Profil `privacy` qui résout à partir
La racine avec DNSSEC local sans Quad9 ou Cloudflare. Aucun tiers ne voit le modèle
Consultation. Nécessite de télécharger le Unbound officiel de ZIP et de vérifier
SHA256 L'installateur ne télécharge pas de binaire avec un visage aveugle.
- Pont **DoH / Tor**: AdGuard Home parle avec `127.0.0.1:5336` du pont
(`doh-tor-bridge.js`) monte la `127.0.0.1:9050` en Quad9 DoH. Réformes
production de `http_proxy`, qui ne couvre pas dnsproxy DNS. Sans
Si le pont descend, le DNS est fermé.
- **Profils DNS commutables:** `tor` (par défaut), `speed`, `censorship` et
`privacy`. Le bloc `FORTRESS-UPSTREAM` est réécrit avec dossier,
`--check-config` et validation automatique du renversement. Le vieux YAML sans
Les marqueurs sont migrés en conservant des filtres, des utilisateurs et d'autres clés.
- **Plaque anti-manipulation**: ACL non lu, récupération automatique à partir de
services, veillez chien avec répétition toutes les 5 minutes, gardez toutes les 10 minutes,
Règles d'arrivée pour le panneau / SOCKS / Contrôle / DNSPort / Unbound et SHA256
avec restauration de script.
- **confidentialité du navigateur**: Firefox avec une empreinte digitale uniforme (zone horaire)
UTC, langue en -US), cookies isolés et désactivés WebRTC Chrome / Edge sans
cookies tiers et direct WebRTC. Réversible.
- **Duren protocoles locaux**: LLMNR, NetBIOS sur TCP / IP, WPAD et
SMBv1 (serveur et client) désactivé avec un statut réversible et `-Undo`.
Fermez l'empoisonnement et le NTLM sur le réseau local.
- **Version 2.0.2 Fiable**: `workflow_dispatch` nécessite une balise existante, fait
commande exacte, rejette les branches, calcule le titre et vérifie que ZIP
contient tous les fichiers en version. Un emploi d'IC répète cette comparaison
A chaque poussée.
- Suite **avec 23 vérifications**: comprend le pont et l'absence de
Connexions directes AdGuard DNS.

## Installation

```powershell
# Desde una PowerShell de administrador
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Profil actif (facultatif, recommandé si votre priorité est la vie privée):

```powershell
# 1. Descarga el ZIP oficial de Unbound para Windows y calcula su hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Despliega el resolutor (solo loopback, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Activa el perfil y reinicia AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

Pour revenir au profil DoH par Tor: `apply-dns-profile.ps1 -Profile tor -Restart`.

## Mise à jour de 2.0.4 / 2.0.2 / 2.0.3

1. Copier `config/.env` (ne pas perdre).
2. Exécute l'installateur; conserve `AdGuardHome.yaml` existant mais `-Force`.
3. Ajoutez `DNS_PROFILE=tor` à votre `.env` (ou laissez le profil écrire). Les
installateur migre le bloc DNS et enregistre automatiquement le pont.
4. Exécuter `scripts\protect-fortress.ps1` pour appliquer ACL, Guardian et
Un manifeste d'intégrité.
5. Redémarrez et vérifiez avec la suite 23 points.
6. Si vous mettez à jour à partir de 2.0.2 ou 2.0.3, lancez
`scripts\harden-network-protocols.ps1` et `scripts\repair-system.ps1`
(L'installateur copie et applique actuellement le durcissement).
7. Redémarrer pour compléter NetBIOS / SMBv1 Rerun Suite et la demande
Sortie 0 avec 23 / 23.

## Vérification du colis

Le ZIP est généré avec `git archive` et le flux de travail se compare à
`git ls-tree -r --name-only <tag>`: si un fichier manque ou demeure, publier
Échec. Vérifiez son intégrité:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## Historique des emballages

- **2.0.6** - Retrait du courrier privé de l'analyseur de projet DNS et de la suite
Pas de changement fonctionnel.
- **2.0.5** - analyseur en temps réel, SMTP / DPAPI courrier privé avec `.eml`
local, optionnel 5336 pont et 23 contrôles adaptés à 5350 en amont.
- **2.0.4** - vérification complète 23 / 23, ACL / Heartbeat, multiple, NetBIOS et
tests stricts Retraite. DNS final `127.0.0.1` approuvé après
vérifier que le routeur rejette DHCP-DNS.
- **2.0.3** - Patch de sécurité des protocoles locaux (LLMNR, NetBIOS, WPAD
et SMBv1) et DoH / Tor pont pour fermer dnsproxy DNS fuite avec
contrôle les 22 et 23 de la suite.
- **2.0.2** - manuel de sortie validé par étiquette, corps calculé, ZIP comparé
avec un arbre en version et une dette fermée de 2.0.1 (sauf pour effacer `v2.0.0`,
les autorisations de dépôt).
- **2.0.1** - le 2.0.0 ZIP était incomplet (50 des 62 dossiers) parce que le
les dossiers copiés avec une liste manuelle. Maintenant utilisez `git archive`.
- **2.0.0** - première sortie avec profil Failsecure, `AI_MODE` et Docker.
