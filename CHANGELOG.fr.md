# Journal des modifications

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

Tous les changements notables apportés à ce projet seront documentés dans ce fichier.

Le format est basé sur [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
et ce projet adhère à [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.2.3] - 2026-12-14

### Ajouté

- **Intégration native de Snort 2.9.x Win64 IDS sous Windows 11 (`config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)** :
  - Capture IDS passive sur la carte réseau LAN physique via Npcap (`LoopbackSupport=1`, `checksum_mode: none`), coexistant avec `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`) et `tor` (`127.0.0.1:9050`).
  - 27 règles locales (`SID 1000001`–`1000081`) couvrant les domaines surveillés, les pings ICMP sur le LAN, les scans Nmap (SYN/FIN/XMAS/NULL/Payload), SSH (`:22`), RDP (`:3389`), les fuites DNS/DoT sortantes en dehors d'AdGuard/Tor, les protocoles de découverte locale (mDNS/LLMNR/NBT-NS) et les attaques WPAD.
  - Service Windows persistant `SnortIDS` via NSSM, surveillance auto-réparatrice dans `scripts/watchdog.ps1`, rotation automatisée des journaux (`snort-logrotate.ps1`), vérification en 1 clic (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) et retour arrière propre (`revert_snort.ps1`).
  - Observateur de notifications push `ntfy` à haute entropie protégé par DPAPI (`LocalMachine`) acheminé via Tor SOCKS5 (`snort-notify.ps1`) avec limitation de débit par SID, regroupement des rafales et assainissement des points de terminaison IPv4/IPv6.

## [2.2.2] - 2026-12-02

### Ajouté

- **Amorçage d'AdGuard Home `v1.0.0` vérifié par SHA-256 (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)** : installe ou met à niveau automatiquement `AdGuardHome.exe` vers `v1.0.0` après vérification de la somme de contrôle SHA-256 officielle de la version, en conservant `AdGuardHome.yaml`, `.env` et `data/` intacts avec validation `--check-config` et retour arrière.

### Modifié

- **Pile Docker mise à jour vers AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)** : fait passer l'image figée `adguard/adguardhome:v0.107.80` à `adguard/adguardhome:v1.0.0` et `fortress-tor:2.2.2`.

### Corrigé

- **Faux `WARNING` sur la vérification 14 de la tâche planifiée Failsafe (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)** : ajoute `-AtStartup` et une durée `-RepetitionDuration` de 3650 jours à `AdGuardHome_Fortress_Failsafe`, déclenche son exécution initiale lors de l'installation et gère explicitement `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) dans la vérification 14 tout en signalant les codes de sortie hexadécimaux lors des échecs réels.

## [2.2.1] - 2026-12-01

### Corrigé

- **Compatibilité du pare-feu pour le profil `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)** : empêche les règles globales sur le port 53 sortant de bloquer `unbound.exe` en mode récursif, en basculant les règles adaptées au profil (`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` et `--unbound-uid` sous Linux).
- **Stratégies du navigateur Brave (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)** : applique `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` et `WebRtcIPHandlingPolicy` sous `HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`.
- **Durcissement des modèles AdGuard Home & Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)** : désactive `hostsfile_enabled` et `handle_ddr`, réduit `statistics.interval` à `24h` et ajoute la protection contre le rebond DNS (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` et `harden-short-bufsize: yes` à Unbound.
- **Alignement des valeurs par défaut de Tor (`config/torrc.template`, `docker/torrc`)** : `NumEntryGuards 1` (Proposal 236), `MaxCircuitDirtiness 600` (10 min alignées sur `IsolateSOCKSAuth`), en supprimant la surcharge ignorée `CircuitBuildTimeout 10`.
- **Cache HMAC uniquement et quarantaine TTL d'AI Sentinel (`scripts/ai_dns_guard.js`)** : stocke des condensats HMAC salés avec une expiration de 24 h dans `data/checked_domains.json` (migration automatique des anciens tableaux en texte clair) et applique des blocages bornés expirants (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **Auditeur de listes de filtres externes (`scripts/audit-filter-lists.ps1`)** : inspecte les listes tierces en cache sous `data/filters` pour détecter des injections `$dnsrewrite` inattendues ou des surcharges de liste d'autorisation `@@`.
- **Gigue factice CSPRNG (`scripts/decoy_dns.js`)** : remplace `Math.random()` par une temporisation à distribution triangulaire `crypto.randomInt`.
- **Lanceurs immunisés contre le détournement de PATH (`launchers/*.cmd`, `launchers/*.vbs`)** : abandonne la recherche de `node` / `node.exe` nus dans le PATH au profit de chemins d'installation absolus de confiance (fermeture sécurisée en cas d'échec).
- **Pile Docker durcie (`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)** : ajoute `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, `adguard/adguardhome:v0.107.80` figé et `fortress-tor:2.2.1`.
- **Honnêteté documentaire, EOL et synchronisation GitHub Wiki (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)** : `.gitattributes` LF/CRLF déterministe, `SECURITY.md` purement en espagnol, documentation explicite de l'exposition au FAI en mode `privacy` (`53/UDP`) et des serveurs en amont `Quad9 + Cloudflare` (`DOH_UPSTREAMS`), ainsi que la synchronisation du Wiki supprimant les modifications dangereuses de `ServiceDll`.

### Modifié

- **Nouvelle feuille de route unifiée jusqu'à `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)** : supprime les fichiers obsolètes `docs/ROADMAP*.md` et `docs/ROADMAP-3.0.0*.md` et planifie chaque niveau de sécurité avec des critères de sortie vérifiables (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### Ajouté

- **Confidentialité renforcée du pont DoH/Tor (`scripts/doh-tor-bridge.js`)** : suppression de
  l'empreinte `User-Agent` unique, ajout du remplissage EDNS0 RFC 8467 par blocs de 128 octets
  (`--padding-block`) pour masquer la longueur des requêtes dans TLS/HTTP2, et ajout d'une
  rotation périodique des identifiants SOCKS5 RFC 1929 (`IsolateSOCKSAuth`,
  `--circuit-rotation-ms`, 10 min par défaut).
- **Authentification obligatoire sur Tor `ControlPort 9051` (`config/torrc.template`,
  `scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
  `scripts/watchdog.ps1`)** : `CookieAuthentication 1` activé par défaut plus l'assistant
  partagé `Get-FortressTorAuthCommand` (mot de passe ou cookie hexadécimal) et une
  migration idempotente via `-EnsureControl`.
- **Blocage anti-contournement pour DoQ et les IP DoH publiques (`scripts/install_fortress.ps1`,
  `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
  `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
  `scripts/linux/nftables-fortress.sh`)** : bloque le trafic sortant DNS-over-QUIC
  (`853/UDP`) et le trafic TCP/UDP `443` direct vers les IP de résolveurs DoH publics connus
  à la fois dans le Pare-feu Windows et dans `nftables`.
- **Chiffrement DPAPI pour les secrets de `config/.env` (`scripts/protect-env-secrets.ps1`,
  `scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js`)** : protège
  `ADGUARD_PASSWORD`, `GEMINI_API_KEY`, les jetons d'alerte et `TOR_CONTROL_PASSWORD`
  au repos à l'aide de `DPAPI:<base64>` (`LocalMachine`), déchiffrés de manière transparente par
  PowerShell et Node.js.
- **Appels Gemini routés via Tor dans AI Sentinel (`scripts/ai_dns_guard.js`)** :
  `AI_USE_TOR=1` activé par défaut achemine `generativelanguage.googleapis.com:443`
  à travers Tor SOCKS5 (`127.0.0.1:9050`) en mode fail-closed (aucun repli vers le réseau clair).
- **Vérification de signature Authenticode (`scripts/integrity-check.ps1`)** : le
  manifeste d'intégrité SHA-256 couvre désormais `AdGuardHome.exe`, `node.exe`,
  `unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` et `tor.exe` ainsi que le
  statut Authenticode et les empreintes des signataires.
- **Sécurité de la chaîne d'approvisionnement GitHub (`.github/workflows/*.yml`,
  `tools/check-mermaid.js`)** : épinglage de chaque GitHub Action sur des SHA de commit
  immuables, ajout d'attestations de provenance de build SLSA aux versions
  (`actions/attest-build-provenance`), activation de l'analyse JavaScript **CodeQL**,
  et ajout de la validation automatique de la syntaxe Mermaid en CI.
- **Suite à 28 vérifications (`scripts/test_fortress.ps1`)** : ajoute la vérification 28 contrôlant
  l'authentification `ControlPort` et les règles anti-contournement `DOQ_853` / `DOH_IPs`.

## [2.1.0] - 2026-12-01

### Ajouté

- **Ponts Tor assistés (`scripts/tor-bridges.ps1`)** : détecte le blocage de Tor en
  lisant `status/bootstrap-phase` sur `ControlPort 9051` (migration idempotente
  avec `-EnsureControl`) ou les échecs persistants de sortie
  (`firstFailureAt`), et applique `snowflake` ou `obfs4` après l'exécution de
  `tor.exe --verify-config`, en enregistrant une sauvegarde `.bak-bridges-*` et en prenant en charge
  `-Undo`. Ajoute `-TorrcPath` pour les tests sur copie temporaire et une validation stricte
  des lignes `obfs4` (`cert=`).
- **Rotation vérifiée des serveurs en amont (`scripts/rotate-upstream.ps1`)** : sonde
  la résolution et DNSSEC (bit `AD`) avant de basculer parmi les candidats en boucle locale
  (`5336`, `5350`, `5335` ou `UPSTREAM_CANDIDATES` dans `.env` ; restreint à
  `5335` sous `privacy`). Activation volontaire (`UPSTREAM_ROTATION=1`), tâche planifiée quotidienne
  `AdGuardHome_Fortress_UpstreamRotate` (04:00, SYSTEM), invariants YAML avant
  écriture, `--check-config` et retour arrière automatique si la sonde sur le port 53 après basculement
  échoue.
- **Alertes externes optionnelles (`scripts/fortress-alerts.ps1`,
  `scripts/fortress-health.ps1`)** : notifications via `ntfy` (`https://` ou
  `http://127.0.0.1`/`localhost` uniquement) et Telegram (TLS 1.2+ imposé sous
  PowerShell 5.1) lorsque le pipeline échoue ou que le mécanisme de secours passe en mode d'urgence.
  Envoie uniquement l'hôte, le niveau, le code, un message fixe et l'horodatage UTC (jamais les requêtes),
  avec limitation de débit par `ALERT_MIN_INTERVAL`.
- **Règles anti-fuite Linux (`scripts/linux/nftables-fortress.sh`)** : table
  `inet fortress` isolée utilisant l'UID numérique de Tor (`id -u` ou `--tor-uid N`),
  `--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove`, `--status`
  et conseils de persistance sans modifier `/etc/nftables.conf` automatiquement.
- **Suite étendue à 27 vérifications (`scripts/test_fortress.ps1`)** : ajoute les vérifications
  24–27 (`privacy` sans tiers, alertes optionnelles sans données de requête, sortie Tor
  directe ou par pont, et rotation des serveurs en amont sans dérive).
- **Vérifications CI préventives (`tools/check-ps-param-collisions.ps1` et
  `.github/workflows/main.yml`)** : détection AST des collisions entre variables et paramètres
  switch, `bash -n`/`shellcheck` sur les scripts shell Linux, cohérence de version
  (`package.json` / `CHANGELOG.md` / `README*.md`) et couverture des scripts de déploiement
  dans `$scriptsToCopy`.

### Corrigé

- **`scripts/tor-bridges.ps1`** : correction de la collision locale `$check` avec `[switch]$Check`
  (`$configCheck`), validation de chemin manquante dans `-Undo`/`-Apply`, vérifications réelles de l'état
  des services dans `-Restart` et avertissement non bloquant dans `-Apply ... -DryRun`
  lorsque le binaire de transport est absent.
- **`scripts/rotate-upstream.ps1`** : réécriture de `Set-DnsListKey` en une seule passe
  (corrige la duplication `dns:`/`upstream_dns:`), diff `-DryRun` compact (40 lignes
  max), renommage de `$profile` -> `$dnsProfile` et persistance de l'état de retour arrière diagnostique
  (`verified=false`).
- **`scripts/watchdog.ps1`, `scripts/install_fortress.ps1`,
  `scripts/uninstall_fortress.ps1`** : temporisation pour la journalisation d'événements `TOR_PORT_DOWN`,
  migration idempotente des 7 clés optionnelles dans `config/.env` en préservant les
  ACL et les valeurs existantes, et suppression de `AdGuardHome_Fortress_UpstreamRotate`
  ainsi que des fichiers d'état 2.1.0 lors de la désinstallation.

### Migration et vérification

- **Mise à niveau depuis 2.0.x** : relancez `scripts/install_fortress.ps1` en tant
  qu'Administrateur (ou copiez les nouveaux scripts, enregistrez
  `AdGuardHome_Fortress_UpstreamRotate` et régénérez le manifeste avec
  `integrity-check.ps1 -Create`) ; les clés optionnelles manquantes sont ajoutées à
  `config/.env` sans modifier les identifiants existants.
- **Tests exécutés** : suite à 27 vérifications, rotation sur copie temporaire (YAML avec et sans
  marqueur + rejet du candidat invalide `127.0.0.1:59999`), écouteur HTTP local pour
  `ntfy` + simulation Telegram locale (vérifiant `ALERTS_ENABLED=0`, le rejet du HTTP externe
  en clair et `ALERT_MIN_INTERVAL`), `tor-bridges.ps1` (`-VerifyConfig`,
  `-EnsureControl`, `-Apply`, `-Undo -DryRun`), `bash -n`, `node --test tests/`,
  `validate_fortress_config.py` et `markdownlint-cli2`.
- **Limites connues** : la livraison en direct vers des serveurs Telegram externes n'a pas été testée
  (validée face à une simulation HTTP locale) ; le profil `privacy` en direct n'a pas été testé
  car Unbound n'est pas installé sur l'hôte local.

## [2.0.6] - 2026-11-30

### Ajouté

- **Documentation bilingue** : un miroir en anglais de toute la documentation
  (`README.en.md`, `SECURITY.en.md`, `CONTRIBUTING.en.md`, `AUDITORIA.en.md`,
  `PROMPT-ANTIGRAVITY.en.md`, `CHANGELOG.en.md`, `docker/README.en.md` et les
  fichiers `docs/*.en.md`), avec un sélecteur de langue en haut de chaque document.
  L'espagnol reste la langue principale ; aucun fichier n'a été supprimé ni renommé.

### Supprimé

- **Canal de messagerie électronique privée** : `scripts/alert-email.ps1`, la configuration SMTP
  et la génération de `.eml` sont retirés. Le courrier électronique est un sujet distinct du serveur
  DNS ; l'analyseur consigne ses alertes dans `data/analyzer-events.jsonl` et dans
  `analyzer.log`.

### Modifié

- **Analyseur (`scripts/fortress-analyzer.ps1`)** : le paramètre `-NoEmail` et
  toute dépendance au canal de messagerie sont supprimés. Les réparations, l'état et les événements
  ne changent pas.
- **Version du paquet** : `2.0.6`.

## [2.0.5] - 2026-11-30

### Ajouté

- **Analyseur en temps réel (`scripts/fortress-analyzer.ps1`)** : un cycle chaque minute
  avec état JSON, événements JSONL et un journal avec rotation. Il vérifie les services, le DNS UDP/TCP,
  Tor SOCKS/DNSPort, les cartes réseau, les règles anti-fuite, le battement de cœur, le CPU, la RAM, le disque,
  l'IPv6 et les connexions directes d'AdGuard. Il répare les services, le DNS, le pare-feu et
  l'amont ; il redémarre AdGuard après deux échecs avec une période de temporisation.
- **Messagerie électronique privée (`scripts/alert-email.ps1`)** : SMTP avec TLS et mot de passe
  DPAPI, un message `.eml` local avec une ACL privée et une configuration hors
  Git dans `config/alert-email.json`. Sans SMTP/destinataire, aucun compte n'est inventé :
  le canal est prêt et le `.eml` local constitue la livraison disponible.
- **Documentation (`docs/ANALYZER-AND-PRIVATE-MAIL.md`)** : fonctionnement, état,
  réparations, configuration SMTP, limites et modèle de confidentialité.

### Modifié

- **Pont optionnel 5336** : le chien de garde, `fortress-health.ps1` et la vérification 23 ne
  l'exigent que si `AdGuardHome.yaml` le déclare comme serveur en amont. Avec le profil
  actuel (`127.0.0.1:5350`), un ancien pont cassé ne génère plus d'échec
  et ne bloque plus la validation d'AdGuard.
- **Tâche `AdGuardHome_Fortress_Analyzer`** : enregistrée chaque minute en S4U,
  masquée, avec une instance unique et une limite de cinq minutes. Elle est supprimée par le
  programme de désinstallation.
- **Version du paquet** : `2.0.5`.

### Corrigé

- **DNS IPv4/IPv6 sur toutes les interfaces** : le mécanisme de secours, l'installateur et
  `repair-system.ps1` définissent `127.0.0.1` sur chaque carte non-loopback dotée d'une IP,
  y compris les cartes Wi-Fi, virtuelles et déconnectées. Ils n'ajoutent `::1` que si la pile IPv6
  est activée ; avec `DisabledComponents=255`, IPv6 n'est pas modifié et il n'y a
  aucune fuite via ce protocole. Les serveurs DNS IPv6 `fec0:...` laissés sur des interfaces
  cachées sont supprimés.
- **Vérification 17 étendue** : exige IPv4 `127.0.0.1`, IPv6 `::1`, AdGuard à l'écoute
  sur `::1:53` et une véritable requête IPv6. Cela reste une suite à 23 vérifications.

### Documentation

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`** : portée, commandes de vérification,
  limites et retour arrière du changement DNS par interface.
- README et dépannage mis à jour pour le Wi-Fi et IPv6.

## [2.0.4] - 2026-11-28

Vérification complète de la forteresse sous Windows 11 et correction des défaillances qui
empêchaient d'atteindre 23/23.

### Ajouté

- **Vérification documentée (`docs/VERIFICACION-2026-11-28.md`)** : base 20/23,
  causes profondes, modifications, preuves finales 23/23 et limites connues.
- **Sonde DNS robuste dans la suite** : les tests 4, 5, 6 et 18 utilisent
  `Test-FortressDnsQuery` avec délai d'expiration, port et RCODE explicites, au lieu de
  `Resolve-DnsName -QuickTimeout`/`nslookup -port`.
- **Réparation consolidée (`repair-system.ps1`)** : ACL, règles entrantes 3000/9050, tâches S4U,
  durcissement, attente DNS active et manifeste.
- **Diagnostic DHCP (`test-dhcp-mode.ps1`)** : mesure le DHCP avec les règles
  temporairement désactivées et restaure toujours `127.0.0.1`.
- **Tests durcis** : les tests 1/3 rejettent les liaisons hors boucle locale ; le test 2 exige
  la confirmation de `IsTor` ; le test 14 exige un mécanisme de secours actif ; le test 16 avertit si le
  hachage est manquant ; le test 19 avertit si le chien de garde/la garde sont désactivés ; le test 21 avertit si
  `integrity-check.ps1` est manquant. La suite retourne un code de sortie 1 sur tout FAILED/WARN ;
  `repair-system.ps1` retourne un code de sortie 1 si le DNS n'est pas prêt.

### Modifié

- **Le chien de garde et la garde** sont enregistrés avec l'utilisateur actuel en S4U/Highest, et non
  en tant que SYSTEM, car le `permcheck` d'AdGuard supprime SYSTEM de l'ACL.
- **`repair-system.ps1`** ne modifie le DNS système qu'avec `-SetSystemDns` ; auparavant,
  il le fixait à `127.0.0.1` à chaque exécution.
- **L'installateur** copie `fortress-health.ps1`, `fortress-doctor.ps1`, `dns-probe.js`
  et `set-adguard-upstreams.js`, et enregistre le chien de garde avec le compte
  actuel.
- **Le test 17** retourne WARN si le DNS est automatique : il s'agit de l'activation finale en attente,
  pas d'une défaillance de la forteresse.

### Corrigé

- **Battement de cœur périmé (test 13)** : ACL de `watchdog.heartbeat` et tâche active du chien de garde ;
  battement de cœur frais en 10-22 s.
- **Accès refusé à `fortress.manifest.json` et `edition-hardening.report.json`
  (test 21)** : ACL en lecture pour Users et manifeste régénéré (38 fichiers).
- **NetBIOS en attente (test 22)** : `network-hardening.state.json` avec écriture pour
  Administrators ; code de sortie 0 pour `harden-network-protocols.ps1`. Nécessite un redémarrage pour une
  efficacité complète.

### Notes

- Le DNS automatique (DHCP) ne résout pas tant que les règles
  `AdGuard_Block_Outbound_DNS_UDP/TCP` sont actives (Program=Any,
  RemotePort=53) ; l'état fonctionnel est `127.0.0.1` et `AdGuardHome_DNS_Failsafe`
  l'y maintient. Il ne doit pas être désactivé sans plan alternatif.
- Le test DHCP contrôlé a confirmé que le routeur `192.168.0.1` rejette les requêtes
  DNS même avec le pare-feu ouvert ; l'utilisateur a approuvé l'état final
  `127.0.0.1`.
- **Version du paquet** : `2.0.4`.
- Suite finale : **23/23**. Publié sur la branche `main` de
  `github.com/jpscalero/adguardhome-tor-dns-fortress` avec le commit de version
  2.0.4. Aucune étiquette ni version publiée n'a été créée automatiquement.

## [2.0.3] - 2026-11-26

Correctif de sécurité : il ferme la découverte de noms et SMBv1, les vecteurs classiques
d'empoisonnement et de relais d'identifiants sur les réseaux locaux.

### Ajouté

- **Durcissement des protocoles locaux (`scripts/harden-network-protocols.ps1`)** : désactive
  LLMNR (`EnableMulticast=0`), NetBIOS sur TCP/IP sur toutes les cartes
  (`NetbiosOptions=2`), WPAD (`AutoDetect=0` et `DisableWpad=1`) et SMBv1
  (serveur et client `mrxsmb10`). Il enregistre l'état d'origine dans
  `network-hardening.state.json` et s'annule avec `-Undo` ; `-DryRun` affiche
  l'état sans rien toucher.
- **Installation pour débutants (`docs/INSTALACION-FACIL.md`)** : un guide étape par étape pour
  quelqu'un qui n'a jamais utilisé GitHub, PowerShell ou Tor, avec des liens de téléchargement,
  les avertissements SmartScreen et le dépannage de base.
- **Installateur en double-clic (`INSTALAR.cmd`)** : il s'élève automatiquement, prépare
  l'utilisateur créé dans l'assistant AdGuard Home, génère `config\.env`, télécharge
  Node portable s'il est absent, applique la configuration et démarre les services. Il
  inclut `COMPROBAR.cmd` et `DESINSTALAR.cmd` pour un usage quotidien.
- **Vérification 22 de la suite** : vérifie LLMNR, WPAD, NetBIOS et SMBv1.
- **Pont DoH sur Tor (`scripts/doh-tor-bridge.js`)** : écoute le DNS sur
  `127.0.0.1:5336` (UDP/TCP) et l'envoie à Quad9 en DoH à travers
  `127.0.0.1:9050`, en validant le certificat TLS et en transférant le bit DO.
  AdGuard Home n'ouvre plus de connexions DNS directes vers Internet.
- **Vérification 23 de la suite** : vérifie le pont, ses écouteurs et qu'AdGuard n'a aucune
  connexion directe établie vers 53/443/853.

### Modifié

- **Installateur** : nouveau commutateur `-SkipNetworkHardening` ; le durcissement réseau est appliqué
  après la confidentialité du navigateur. Le profil DNS par défaut devient `tor` et enregistre la
  tâche `AdGuardHome_Fortress_DoHBridge` avec une répétition toutes les 5 minutes.
  `-SkipUnbound` ne saute désormais qu'Unbound, pas le profil DNS.
- **Désinstallateur** : annule le durcissement réseau et supprime son état avec
  `-RemoveData`.
- **Suite de tests** : passe de 21 à 23 vérifications (22 réseau local, 23 pont DoH/Tor
  et fuites directes).
- **Version du paquet** : `2.0.3`.

### Corrigé

- **Fuite DNS via `http_proxy`** : AdGuard Home n'applique `http_proxy` qu'à son
  client HTTP. `dnsproxy` ne prend pas en charge `socks5://` dans les serveurs en amont, donc les requêtes
  DoH allaient directement vers Quad9/Cloudflare. Désormais, les profils `tor`, `speed` et
  `censorship` pointent vers le pont local `127.0.0.1:5336` ; le pont est
  le seul élément qui communique avec `127.0.0.1:9050`. Aucun repli direct : si le pont
  tombe, le DNS échoue en fermeture sécurisée. DNSSEC reste validé chez Quad9 et `.onion` sur 5350.
- **Bogue `Resolve-DnsName -Port`** : PowerShell 5.1 ne possède pas ce paramètre. Les
  vérifications Unbound (`setup-unbound.ps1`) et la suite utilisent désormais `nslookup -port=...`,
  qui distingue également la véritable réponse du serveur.

### Notes de migration

- La première exécution sur un `AdGuardHome.yaml` précédent migre le bloc DNS : il conserve
  les filtres, les utilisateurs et les clés restantes, crée une sauvegarde et valide avec
  `--check-config`. Si le pont n'écoute pas sur 5336, le profil n'est pas
  appliqué.
- NetBIOS et SMBv1 peuvent nécessiter un redémarrage pour que le changement soit complet. Désactiver
  SMBv1 rompt la compatibilité avec de très vieilles machines (Windows XP/2003 et certains NAS) : utilisez
  `harden-network-protocols.ps1 -Undo` pour revenir en arrière.

## [2.0.2] - 2026-11-25

Clôture de la dette opérationnelle de la 2.0.1 et saut vers la Phase 5 : la forteresse ne
dépend plus d'un résolveur tiers et résiste mieux aux altérations locales.

### Ajouté

- **Propre résolveur récursif (`config/unbound.conf.template`,
  `scripts/setup-unbound.ps1`)** : Unbound écoute uniquement sur `127.0.0.1:5335`,
  résout depuis la racine, valide DNSSEC avec une ancre de confiance RFC 5011 et n'écrit
  aucun journal de requêtes. L'installateur vérifie le SHA256 du ZIP officiel et enregistre
  un service ou une tâche ; `-Undo` le supprime.
- **Profils DNS (`scripts/apply-dns-profile.ps1`)** : `privacy` (récursif propre),
  `speed` (DoH parallèle sur Tor) et `censorship` (DoH avec délais d'expiration longs pour
  les réseaux hostiles). Il réécrit uniquement le bloc `FORTRESS-UPSTREAM`, crée une
  sauvegarde, valide avec `--check-config` et revient en arrière en cas d'échec. Nouveau
  `DNS_PROFILE` dans `config/.env`.
- **Couche anti-altération (`scripts/protect-fortress.ps1`)** : ACL en lecture seule pour
  Users sur les scripts/lanceurs et accès exclusif SYSTEM/Administrators à
  `config`, `data` et `logs` ; récupération automatique d'AdGuardHome, tor, GoodbyeDPI
  et unbound ; chien de garde avec répétition toutes les 5 minutes ; règles de pare-feu entrantes pour
  3000, 9050, 9051, 5350 et 5335.
- **Garde du chien de garde (`scripts/watchdog-guard.ps1`)** : toutes les 10 minutes, il vérifie le
  battement de cœur, recrée la tâche du chien de garde si elle disparaît, démarre les services,
  réactive les règles anti-fuite et restaure les scripts altérés.
- **Intégrité SHA256 (`scripts/integrity-check.ps1`)** : manifeste et copie de référence
  des scripts et du binaire ; `-Create`, `-Verify` et `-Restore`. La suite échoue si un
  hachage a changé.
- **Confidentialité du navigateur (`scripts/harden-browser-privacy.ps1`)** : Firefox avec
  `privacy.resistFingerprinting` (fuseau horaire UTC, langue en-US), isolation des cookies
  et WebRTC désactivé ; Chrome/Edge sans cookies tiers, sans WebRTC
  direct et avec DoH désactivé. Réversible avec `-Undo`.
- **Suite à 21 vérifications** : profil récursif, tâches renforcées, ACL et récupération
  des services, intégrité et règles entrantes.
- **CI du paquet** : une tâche qui compare `git archive` avec `git ls-files` afin qu'un
  ZIP incomplet ne puisse plus jamais être publié.

### Modifié

- **Publication (`release.yml`)** : `workflow_dispatch` exige une étiquette `vX.Y.Z`
  existante, extrait exactement celle-ci, rejette les branches, calcule le titre
  `# Fortress DNS <tag>` et vérifie le contenu du ZIP avant publication.
- **Installateur** : nouveaux commutateurs `-Profile`, `-SkipUnbound`, `-SkipProtection` et
  `-SkipBrowserPrivacy` ; le chien de garde est enregistré avec répétition et la
  garde est ajoutée au déploiement.
- **Désinstallateur** : annule la protection, la confidentialité du navigateur et Unbound, et supprime les
  nouvelles règles entrantes.
- **Version du paquet** : `2.0.2`.

### Corrigé

- **Dette de publication 2.0.1** : la publication manuelle ne peut plus empaqueter la branche `main`
  ni hériter du titre de la version précédente ; le corps est généré à partir de
  `docs/RELEASE-NOTES.md` avec la véritable étiquette.

### Notes de migration

- Rien n'est supprimé. Le profil par défaut reste `speed` ; pour passer en
  récursif : `scripts\setup-unbound.ps1 -PackagePath <zip>` puis
  `scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- La publication `v2.0.0` doit être supprimée manuellement sur GitHub
  (`gh release delete v2.0.0`) ; cela nécessite des permissions sur le dépôt et n'est pas
  automatisé depuis le workflow.


- **Préparation des identifiants (`scripts/preparar-config-inicial.ps1`)** : récupère le
  hachage bcrypt créé par l'assistant AdGuard Home et l'injecte dans le modèle
  durci, sans demander à l'utilisateur d'éditer du YAML ou de générer des hachages.
- **Services automatiques (`scripts/instalar-servicios.ps1`)** : enregistre et démarre
  AdGuard Home, Tor et, s'il est disponible, GoodbyeDPI. Si GoodbyeDPI est absent, il
  avertit et continue.
- **Profils par édition de Windows (`scripts/windows-edition.ps1`)** : détecte Home,
  Pro, Pro for Workstations, Pro Education, Education, Enterprise, LTSC, IoT et
  Server ; attribue un niveau et décide quels modules de durcissement sont appliqués.
- **Durcissement par édition (`scripts/apply-edition-hardening.ps1`)** : applique la
  journalisation du pare-feu, la journalisation du Client DNS et l'audit Defender (ASR/NP/CFA) sur Pro ou
  supérieur ; vérifie AppLocker, App Control, Credential Guard, BitLocker,
  Hyper-V/Sandbox et Application Guard sans les activer ; génère
  `edition-hardening.report.json` et enregistre l'état réversible dans
  `edition-hardening.state.json`. Prend en charge `-DryRun`, `-Undo` et `-Edition`.
- **Documentation par édition (`docs/EDICIONES-WINDOWS.md`)** : matrice complète par édition,
  explication d'Ethernet et cas particuliers (IPv6 uniquement, portails captifs, VPN,
  cartes virtuelles).

### Modifié

- **`install_fortress.ps1`** : nouveaux commutateurs `-EditionProfile` et `-SkipEditionHardening` ;
  l'installateur affiche le profil détecté, copie les scripts d'édition
  et applique le durcissement correspondant après le DoH des navigateurs.
- **`install_fortress.ps1`** : nouveau commutateur `-SkipDiagnostics` afin que l'installateur facile
  exécute la vérification finale après le démarrage des services, au lieu d'avant.
- **Suite de diagnostic (`scripts/test_fortress.ps1`)** : affiche le profil Windows et
  le résumé du durcissement par édition sans modifier les vérifications existantes ; ajoute la vérification
  17, qui contrôle que le DNS IPv4 réel de Windows pointe vers `127.0.0.1` sur les
  cartes physiques actives.
- **Désinstallateur (`scripts/uninstall_fortress.ps1`)** : annule le durcissement par édition
  avec `apply-edition-hardening.ps1 -Undo` avant de supprimer les données.

### Corrigé

- **Fuite de module lors du forçage d'un profil d'édition** : `-Edition Enterprise` sur une machine
  Pro activait le rapport Enterprise, et sur Home il pouvait activer la journalisation du pare-feu,
  la journalisation du Client DNS et ce même rapport, car ces modules déclaraient
  `Available = $true` et ne regardaient que le niveau demandé. Désormais, l'édition réelle
  borne toujours le profil demandé (`Tier` ne dépasse jamais `DetectedTier`) et chaque
  module vérifie également le niveau détecté, de sorte qu'une machine Home n'exécute rien de Pro, Pro
  rien d'Education et aucune d'elles le rapport Enterprise. Un profil forcé
  au-dessus de l'édition s'affiche comme `(forced, limited to …)` avec un avertissement visible.
- **Accents et symboles corrompus dans la console** : Windows PowerShell 5.1 écrivait
  avec la page de codes OEM et la suite affichait `T?nel`, `Resoluci?n` et `???` dans
  l'en-tête. Le nouvel assistant `scripts/console-utf8.ps1` définit la sortie UTF-8 du processus
  et est chargé depuis chaque script, si bien que `COMPROBAR.cmd` et les exécutions directes affichent désormais
  correctement les accents et le bouclier, sans toucher à la configuration système.
- **Vérification administrateur dans les fichiers `.cmd`** : `fltmc filters` est utilisé au lieu de
  `net session`, qui n'est pas fiable sous Windows Home.
- **UTF-8 BOM dans les scripts PowerShell** : l'en-tête a été ajouté aux cinq scripts
  qui en étaient dépourvus et la CI le vérifie désormais à chaque exécution.
- **DoH Firefox (`harden-browser-doh.ps1`)** : `policies.json` est écrit sans
  BOM, une copie `.fortress-bak` est conservée avant sa modification et `-Undo` restaure cette
  copie ou ne supprime que `DNSOverHTTPS`, sans supprimer d'autres stratégies.
- **Services (`instalar-servicios.ps1`)** : AdGuard Home est installé depuis son propre
  dossier et le script n'échoue plus si Tor, AdGuard ou GoodbyeDPI étaient déjà
  en cours d'exécution ; il peut être répété en toute sécurité.
- **Documentation** : l'exemple de sortie du README reflète les 16 vérifications réelles, la
  description du résolveur correspond au modèle et l'avertissement de leurre est documenté comme
  `WARNING`, et non comme `FAILED`.

## [2.0.1] - 2026-11-24

### Corrigé

- **Paquet de publication incomplet** : le workflow copiait des dossiers à partir d'une liste manuelle et
  le ZIP 2.0.0 est sorti sans `docker/` ni `.github/` (50 entrées sur 62). Il
  utilise désormais `git archive`, qui empaquette exactement les fichiers versionnés et ne peut
  rien oublier.

## [2.0.0] - 2026-11-24

Consolidation des correctifs éprouvés en production et des améliorations de confidentialité
en attente. Rien n'est supprimé : tout ce qui vient de la 1.0.0 fonctionne toujours.

### Ajouté

- **Mécanisme de secours réseau (`scripts/failsafe-dns.ps1`)** : une vérification toutes les deux minutes avec
  une sonde TCP sur le port 53. Il restaure `127.0.0.1` et les règles anti-fuite si AdGuard
  répond, et passe en mode d'urgence (DNS public et règles désactivées) s'il ne répond pas.
  Il n'écrase jamais un DNS étranger à la forteresse et prend en charge `-DryRun`, `-Trace`
  et `-Restore`.
- **Durcissement des secrets (`scripts/harden-env-acl.ps1`)** : supprime l'héritage de
  `config/.env`, ne laisse que SYSTEM, Administrators et le propriétaire, et enregistre
  l'ACL d'origine pour revenir en arrière avec `-Restore`.
- **Node portable vérifié (`scripts/bootstrap-node-portable.ps1`)** : télécharge le
  ZIP officiel, vérifie le SHA256 par rapport à `SHASUMS256.txt` et le dépose dans
  `<fortress>\node` sans toucher au registre (évite l'erreur MSI 1603).
- **Lanceurs robustes** : `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
  `ocultar_guardia.vbs` et `ocultar_decoy.vbs` résolvent les chemins et `node.exe`
  portable, même lorsque le chien de garde les exécute en tant que SYSTEM.
- **DoH des navigateurs désactivé (`scripts/harden-browser-doh.ps1`)** : stratégies Chrome, Edge et
  Firefox afin qu'ils ne contournent pas AdGuard Home, avec `-Undo`.
- **`AI_MODE` dans la sentinelle** : `off`, `local` (Ollama), `aggregate` (hachage salé,
  par défaut) et `full`. En mode `aggregate`, le domaine ne quitte jamais la machine.
- **Règles anti-fuite étendues** : blocage sortant de 853/TCP (DoT) et 5353/UDP
  (mDNS), en plus de 53/UDP et 53/TCP.
- **Suite à 16 vérifications** : ACL `.env`, règles 853/mDNS, fraîcheur du battement de cœur, tâche
  failsafe, stratégies DoH et intégrité binaire.
- **Désinstallateur (`scripts/uninstall_fortress.ps1`)** : annule les tâches, les règles, le DNS,
  les stratégies et l'ACL, avec `-DryRun` et l'option `-RemoveData`.
- **Tests unitaires sans réseau (`tests/*.test.js`)** : entropie, apex, balisage,
  caviardage et heuristiques locales avec `node --test`.
- **Vraie CI** : workflow PowerShell (syntaxe + PSScriptAnalyzer), Node (syntaxe +
  tests), invariants de configuration, gitleaks, actionlint et markdownlint. Publication automatique
  par étiquette avec `SHA256SUMS`.
- **Modèles** : tickets de bogue et d'amélioration, modèle de PR, `CODEOWNERS`,
  `dependabot.yml`, `NOTICE` tiers et `docs/LIMITS.md`.
- **Profil Docker/Linux** dans `docker/` (AdGuard Home + Tor) et `docs/LINUX.md`.

### Modifié

- **Chien de garde sans boucles de relance** : il vérifie les identifiants et `AI_MODE` avant
  de démarrer la sentinelle, détecte les lanceurs en cours d'exécution et applique une temporisation de
  5 minutes. Il supprime la fuite de processus `wscript` observée en production (188
  processus).
- **`install_fortress.ps1`** : `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, copie
  des nouveaux scripts, enregistrement de la tâche failsafe et ACL de `.env` à la fin de
  l'installation.
- **`torrc.template`** : `IsolateSOCKSAuth` sur le `SocksPort` et `ClientUseIPv6 0`
  pour éviter les expirations silencieuses de circuits.
- **Suite** : de 10 à 16 vérifications et en-tête mis à jour.

### Corrigé

- **Fuite en lecture de secrets** : l'ACL héritée de `config/.env` incluait un SID de conteneur
  d'application (`S-1-15-3-...`) et permettait aux applications empaquetées de lire la
  clé Gemini et le mot de passe du panneau.
- **Sentinelle sans identifiants** : elle n'est plus relancée dans une boucle infinie ;
  elle avertit une fois et attend cinq minutes.
- **`AI_MODE=aggregate` sans clé** : elle se replie sur des heuristiques locales au lieu
  d'échouer.

## [1.0.0] - 2026-09-30

### Ajouté
- **Tunnel Tor SOCKS5 par serveur en amont (`AdGuardHome.template.yaml`)** : routage strict de toutes les requêtes DNS sortantes vers le proxy SOCKS5 local de Tor (`[https://...] socks5://127.0.0.1:9050`), garantissant que les résolveurs DoH n'observent jamais l'adresse IP source réelle.
- **Suite de diagnostic étendue à 10 tests (`scripts/test_fortress.ps1`)** : vérification automatisée du port 53 UDP, du proxy Tor SOCKS5 (9050), du DNS natif de Tor (5350), de la résolution locale, du mappage IP virtuel `.onion`, du blocage de télémétrie/DGA, du pilote GoodbyeDPI, de la sentinelle IA, du générateur de leurres et de l'état de SharedAccess.
- **Battement de cœur et résilience dans le chien de garde (`scripts/watchdog.ps1`)** : boucle centrale protégée contre les exceptions non gérées avec un fichier `watchdog.heartbeat` pour auditer les cycles manqués et prise en charge de la rotation de circuits Tor (`SIGNAL NEWNYM` sur le port 9051 via `TOR_CONTROL_PASSWORD`).
- **Vérification initiale et réserve mixte dans les leurres (`scripts/decoy_dns.js`)** : contrôle initial de connectivité vers `127.0.0.1` avec recul exponentiel et diversification du trafic avec une réserve mixte (70 % de trafic académique / 30 % de trafic web populaire) pour atténuer la prise d'empreinte.
- **Politiques du dépôt** : ajout de `SECURITY.md` avec une procédure de divulgation responsable et de `CONTRIBUTING.md` avec les normes de codage UTF-8 avec BOM et TypeScript/JavaScript en bibliothèque standard.
- **Documentation de réversibilité** : nouvelle section dans `docs/WINDOWS_PORT_53_FIX.md` détaillant les étapes pour restaurer la configuration Windows d'origine et le service `SharedAccess`.

### Modifié
- **Paramétrage portable (`tools/*.js` et `launchers/*.vbs`)** : remplacement des chemins codés en dur `C:\AdGuardHome` par `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` et résolution dynamique des chemins via `FileSystemObject` dans tous les lanceurs VBScript silencieux.
- **Optimisation de Tor (`config/torrc.template`)** : ajustement `MaxCircuitDirtiness 1800` (30 minutes pour éviter une rotation excessive des circuits), activation de `ControlPort 127.0.0.1:9051`, instructions de chiffrement `HashedControlPassword`, configuration des ponts anti-censure (`UseBridges`) et documentation de chaque directive.
- **Métadonnées du paquet (`package.json`)** : définition de `"engines": { "node": ">=18" }`, scripts de vérification, avertissement informatif `postinstall`, liens vers le dépôt, les bogues et la page d'accueil.
- **Arbitrage sûr du port 53 (`scripts/watchdog.ps1`)** : liste d'autorisation des processus habilités (`dnscache`, `svchost`, `wslhost`, `wslrelay`, `AdGuardHome`) pour éviter l'arrêt accidentel de services essentiels du système d'exploitation.
- **Client HTTP robuste (`scripts/ai_dns_guard.js`)** : agents HTTP/HTTPS dédiés (`keepAlive: false`, `maxSockets: 4`), destruction forcée des sockets lors d'annulations de connexion ou de dépassements de délai, et capture des signaux `SIGINT`/`SIGTERM` pour un arrêt ordonné.

### Corrigé
- **Encodage UTF-8 avec BOM dans les scripts PowerShell** : conversion de `install_fortress.ps1`, `watchdog.ps1` et `test_fortress.ps1` en UTF-8 avec BOM (`0xEF, 0xBB, 0xBF`), corrigeant l'erreur de syntaxe bloquante sous Windows PowerShell 5.1.
- **Suppression de la mutation destructive `ServiceDll`** : la modification `ServiceDll = ipnathlp.dll.disabled` a été retirée de l'installateur, adoptant la solution propre basée sur `IcsDnsEnabled=0` et la suppression des déclencheurs sans dégrader les composants système.
- **Traitement de `.env`** : amélioration de l'analyseur par expressions régulières des variables d'environnement pour ignorer les commentaires et nettoyer les guillemets dans les valeurs.

---

## Mise à jour v2.2.9

Cette traduction est basée sur la version 2.2.3 conservée dans la sauvegarde locale. Les nouveautés 2.2.4–2.2.9 (installateur vérifié SHA-256/Authenticode, notifications Snort fail-closed via Tor, failsafe DNS tolérant, 55 règles Snort et 12 langues) sont détaillées dans [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
