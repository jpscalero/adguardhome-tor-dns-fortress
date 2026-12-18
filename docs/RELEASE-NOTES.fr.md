# Fortress DNS — notes de version

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Ce fichier alimente le corps de la publication (`body_path` dans
> `.github/workflows/release.yml`). Il est conservé **sans numéro de version** : le
> workflow calcule `# Fortress DNS <tag>` et l'ajoute en tête, afin qu'une nouvelle
> version n'hérite jamais du numéro précédent.

Base `2.2.2` plus correctif **`2.2.3`** : intégration native passive **Snort 2.9.x Win64 IDS** (`scripts/setup-snort.ps1`, 27 règles dans `config/local.rules`, observateur push DPAPI/Tor `snort-notify.ps1`, rotation des journaux `snort-logrotate.ps1`, surveillance `watchdog.ps1`, `COMPROBAR_SNORT.cmd` en 1 clic et restauration `revert_snort.ps1`).

## 2.2.3 — Snort 2.9.x Win64 IDS natif sous Windows 11

- **Configuration automatisée et règles paramétrées (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)** : capture passive sur l'adaptateur LAN physique via Npcap en coexistence avec `WinDivert` (GoodbyeDPI), avec 27 règles (`SID 1000001`–`1000081`) couvrant les domaines surveillés, ICMP, scans Nmap (SYN/FIN/XMAS/NULL/Payload), SSH/RDP, fuites DNS/DoT, mDNS/LLMNR/NBT-NS et WPAD.
- **Persistance, alertes et opérations (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)** : service NSSM `SnortIDS`, notifications push `ntfy` chiffrées par DPAPI acheminées via Tor SOCKS5 avec limitation de débit et anonymisation d'IP, rotation automatisée de `alert.ids`, vérification en 1 clic et retour arrière propre.

## 2.2.2 — AdGuard Home v1.0.0 vérifié et vérification Failsafe propre

- **Amorçage officiel d'AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)** : installe ou met à niveau automatiquement `AdGuardHome.exe` vers `v1.0.0` avec vérification SHA-256, validation `--check-config` et retour arrière sans toucher à `AdGuardHome.yaml` ni à `.env`, et met à jour Docker vers `adguard/adguardhome:v1.0.0`.
- **Correction du contrôle 14 de la tâche planifiée Failsafe** : enregistre `-AtStartup` + `-RepetitionDuration`, exécute `AdGuardHome_Fortress_Failsafe` à l'installation et gère `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) dans `scripts/test_fortress.ps1` afin que les installations neuves réussissent `28/28`.

## 2.2.1 — Corrections complètes de bogues et feuille de route 5.0.0

- **Profil `privacy` / Unbound fonctionnel** : coordination automatique du pare-feu par profil dans les scripts Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) et prise en charge de `--unbound-uid` sous Linux (`nftables-fortress.sh`).
- **Durcissement AdGuard / Unbound / Tor / Brave** : `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, Unbound `private-address:` anti-rebinding + `deny-any: yes`, Tor `NumEntryGuards 1` + `MaxCircuitDirtiness 600` et stratégies d'entreprise DoH/WebRTC pour **Brave**.
- **Sentinelle IA et leurre (*Decoy*)** : `checked_domains.json` uniquement HMAC avec TTL de 24 h (zéro historique de domaines en clair), quarantaine expirante (`ai_quarantine.json`, `--list-blocked`, `--unblock`), `scripts/audit-filter-lists.ps1` et temporisation de leurre `crypto.randomInt`.
- **Lanceurs et Docker** : suppression du repli `PATH` nu non sécurisé des lanceurs `.cmd`/`.vbs` ; Docker s'exécute en tant que `USER tor` avec `cap_drop: ALL`, `read_only`, `no-new-privileges` et `adguard/adguardhome:v0.107.80` épinglé.
- **Documentation et feuille de route** : `SECURITY.md` entièrement en espagnol, `.gitattributes`, wiki GitHub nettoyé sans `ipnathlp.dll.disabled` et nouveau [ROADMAP-5.0.0.en.md](ROADMAP-5.0.0.fr.md) remplaçant les anciens fichiers de feuille de route.

## 2.2.0 — Durcissement cryptographique, confidentialité DoH/Tor et chaîne logistique

- **Pont DoH/Tor (`scripts/doh-tor-bridge.js`)** : supprime le `User-Agent` statique, ajoute un remplissage RFC 8467 EDNS0 Padding de 128 octets (`--padding-block`) et effectue la rotation des identifiants RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- **`ControlPort 9051` protégé (`config/torrc.template`, `tor-bridges.ps1`, `watchdog.ps1`)** : `CookieAuthentication 1` activé par défaut avec authentification automatique par cookie/mot de passe via `Get-FortressTorAuthCommand`.
- **Blocage anti-contournement DoQ / IP DoH (`install_fortress.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`, `uninstall_fortress.ps1`, `nftables-fortress.sh`)** : bloque `853/UDP` et le trafic TCP/UDP `443` direct vers les adresses IP connues des résolveurs DoH publics.
- **Secrets `.env` DPAPI (`scripts/protect-env-secrets.ps1`) et IA routée par Tor (`scripts/ai_dns_guard.js`)** : protection au repos via `DPAPI:<base64>` (`LocalMachine`) et tunnelisation `AI_USE_TOR=1` en mode fermé (*fail-closed*) pour les appels à l'API Gemini.
- **Intégrité Authenticode (`scripts/integrity-check.ps1`) et chaîne logistique CI** : vérifications SHA-256 + Authenticode sur les binaires critiques, GitHub Actions épinglées par SHA, analyse JS **CodeQL**, attestations de publication **SLSA Provenance** et validation Mermaid en CI.
- **Suite de 28 contrôles** : ajoute le contrôle 28 (authentification `ControlPort` et règles `DOQ_853` / `DOH_IPs`).

## 2.1.0 — Durcissement réseau et Tor

- **Ponts Tor assistés (`scripts/tor-bridges.ps1`)** : inspection de l'amorçage via `ControlPort 9051` (`-EnsureControl`) et persistance `firstFailureAt` ; applique `snowflake` ou `obfs4` uniquement après `tor.exe --verify-config` avec retour arrière `-Undo`.
- **Rotation vérifiée de l'amont (`scripts/rotate-upstream.ps1`)** : optionnelle (`UPSTREAM_ROTATION=1`, tâche quotidienne `AdGuardHome_Fortress_UpstreamRotate` à 04:00), sondage DNSSEC (`AD`), invariants YAML stricts, `--check-config` et retour arrière automatique en cas d'échec sur le port 53.
- **Alertes externes optionnelles (`scripts/fortress-alerts.ps1`)** : `ntfy` (`https://` ou loopback) et Telegram (TLS 1.2+), envoyant uniquement hôte/niveau/code/heure UTC, sans données de requêtes et avec limitation de débit `ALERT_MIN_INTERVAL`.
- **Anti-fuites Linux (`scripts/linux/nftables-fortress.sh`)** : table isolée `inet fortress` utilisant l'UID numérique de Tor (`--tor-uid N`), `--dry-run` et `--check`.
- **Suite de 27 contrôles** : ajoute les contrôles 24–27 (`privacy`, alertes optionnelles, ponts/sortie Tor et rotation sans dérive).

## Correctif 2.0.6 — la messagerie quitte le serveur DNS

- **Canal de messagerie retiré :** `alert-email.ps1`, la configuration SMTP et les messages `.eml` sont supprimés. La messagerie est un sujet distinct ; l'analyseur enregistre ses alertes dans `data/analyzer-events.jsonl` et `analyzer.log`.
- **Analyseur :** `-NoEmail` disparaît ; les contrôles, réparations et l'état JSON restent identiques.
- **Suite :** toujours 23 contrôles.

## Correctif 2.0.5 — analyseur et courriel privé

- **Analyseur en temps réel :** tâche `AdGuardHome_Fortress_Analyzer` toutes les minutes ; état `data/analyzer-state.json`, événements `data/analyzer-events.jsonl` et journal `analyzer.log`. Il répare les services, le DNS, le pare-feu et l'amont ; redémarre AdGuard après deux échecs et laisse une trace de chaque réparation.
- **Pont 5336 optionnel :** requis uniquement si le YAML le déclare. Le profil actuel utilise le DNSPort Tor `127.0.0.1:5350` ; un ancien pont défaillant ne bloque plus le chien de garde ni le contrôle 23.
- **Courriel privé :** SMTP TLS avec mot de passe DPAPI et `.eml` local muni d'une ACL privée. `config/alert-email.json` est hors de Git ; sans serveur SMTP, expéditeur ni destinataire, il n'y a aucune livraison externe, seulement le message local. Aucun identifiant ni compte n'est inclus dans le paquet.
- **Suite :** toujours 23 contrôles ; le contrôle 23 accepte 5350 ou le pont selon l'amont configuré.

## Correctif 2.0.4 — vérification et clôture

La suite complète est revenue à **23/23** sous Windows 11. Le signal de vie et l'ACL du chien de garde, l'accès au manifeste, le point NetBIOS en attente et les tests pouvant donner de faux positifs ont été corrigés. Toutes les preuves se trouvent dans [`docs/VERIFICACION-2026-11-28.en.md`](VERIFICACION-2026-11-28.fr.md).

- **DNS final :** `127.0.0.1`. Le DHCP a été testé avec les règles anti-fuites ouvertes et le routeur `192.168.0.1` a rejeté les requêtes ; le mécanisme de secours (*failsafe*) conserve `127.0.0.1` afin de ne pas couper Internet.
- **Scripts :** les correctifs ponctuels ont été consolidés dans `repair-system.ps1` ; `test-dhcp-mode.ps1` reste comme outil de diagnostic avec restauration automatique.
- **Tests :** la suite retourne le code de sortie 1 en cas d'échec ou d'avertissement ; les contrôles pour les écoutes externes, la sortie Tor, le mécanisme de secours actif, le hachage et le manifeste ont été durcis.

## Points forts

- **Propre résolveur récursif (Unbound)** : profil `privacy` qui résout depuis la racine avec DNSSEC local, sans Quad9 ni Cloudflare. Aucun tiers ne voit le schéma des requêtes. Il nécessite de télécharger le ZIP officiel d'Unbound et de vérifier son SHA256 ; l'installateur ne télécharge pas de binaires à l'aveugle.
- **Pont DoH/Tor** : AdGuard Home communique avec `127.0.0.1:5336` ; le pont (`doh-tor-bridge.js`) sort par `127.0.0.1:9050` vers Quad9 DoH. Il corrige la fuite produite par `http_proxy`, qui ne couvre pas le DNS de dnsproxy. Aucun repli direct ; si le pont tombe, le DNS échoue en mode fermé (*fail-closed*).
- **Profils DNS commutables** : `tor` (par défaut), `speed`, `censorship` et `privacy`. Le bloc `FORTRESS-UPSTREAM` est réécrit avec une sauvegarde, validation `--check-config` et retour arrière automatique. Les anciens fichiers YAML sans marqueurs sont migrés en préservant les filtres, utilisateurs et clés restantes.
- **Couche anti-altération** : ACL en lecture seule, récupération automatique du service, chien de garde toutes les 5 minutes, garde toutes les 10 minutes, règles entrantes pour panneau/SOCKS/contrôle/DNSPort/Unbound et manifeste SHA256 avec restauration des scripts.
- **Confidentialité du navigateur** : Firefox avec empreinte uniforme (fuseau horaire UTC, locale `en-US`), cookies isolés et WebRTC désactivé ; Chrome/Edge sans cookies tiers ni WebRTC direct. Réversible.
- **Protocoles locaux durcis** : LLMNR, NetBIOS sur TCP/IP, WPAD et SMBv1 (serveur et client) désactivés, avec état réversible et `-Undo`. Cela ferme l'empoisonnement de noms et le relais NTLM sur le LAN.
- **Version 2.0.2 fiable** : `workflow_dispatch` exige une étiquette (*tag*) existante, extrait exactement cette étiquette, rejette les branches, calcule le titre et vérifie que le ZIP contient chaque fichier versionné. Une tâche CI répète cette comparaison à chaque *push*.
- **Suite de 23 contrôles** : inclut le pont et l'absence de connexions DNS directes depuis AdGuard.

## Installation

```powershell
# Depuis un PowerShell administrateur
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Profil récursif (optionnel, recommandé si la confidentialité est votre priorité) :

```powershell
# 1. Télécharger le ZIP officiel d'Unbound pour Windows et calculer son hachage
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Déployer le résolveur (loopback uniquement, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Activer le profil et redémarrer AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

Pour revenir au profil DoH-sur-Tor : `apply-dns-profile.ps1 -Profile tor -Restart`.

## Mise à niveau depuis 2.0.1 / 2.0.2 / 2.0.3

1. Copiez `config/.env` (ne le perdez pas).
2. Exécutez l'installateur ; il conserve le fichier `AdGuardHome.yaml` existant sauf avec `-Force`.
3. Ajoutez `DNS_PROFILE=tor` à votre `.env` (ou laissez le profil l'écrire). L'installateur migre le bloc DNS et enregistre le pont automatiquement.
4. Exécutez `scripts\protect-fortress.ps1` pour appliquer l'ACL, la garde et le manifeste d'intégrité.
5. Redémarrez et vérifiez avec la suite en 23 points.
6. Si vous mettez à niveau depuis 2.0.2 ou 2.0.3, exécutez `scripts\harden-network-protocols.ps1` et `scripts\repair-system.ps1` (l'installateur copie et applique déjà le durcissement).
7. Redémarrez pour finaliser NetBIOS/SMBv1 ; exécutez la suite à nouveau et exigez le code de sortie 0 avec 23/23.

## Vérification du paquet

Le ZIP est généré avec `git archive` et le workflow le compare à `git ls-tree -r --name-only <tag>` : s'il manque un fichier ou s'il y en a un en trop, la publication échoue. Vérifiez son intégrité :

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## Historique d'empaquetage

- **2.0.6** — courriel privé retiré du projet DNS ; analyseur et suite 23/23 sans changement fonctionnel.
- **2.0.5** — analyseur en temps réel, courriel privé SMTP/DPAPI avec `.eml` local, pont 5336 optionnel et contrôle 23 adapté à l'amont 5350.
- **2.0.4** — vérification complète 23/23, ACL/signal de vie, manifeste, NetBIOS et tests stricts ; réparation consolidée. DNS final `127.0.0.1` approuvé après confirmation que le routeur rejette le DHCP-DNS.
- **2.0.3** — correctif de sécurité pour les protocoles locaux (LLMNR, NetBIOS, WPAD et SMBv1) et le pont DoH/Tor afin de fermer la fuite DNS de dnsproxy, avec les contrôles 22 et 23 de la suite.
- **2.0.2** — publication manuelle validée par étiquette (*tag*), corps calculé, ZIP comparé à l'arborescence versionnée et dette 2.0.1 clôturée (sauf la suppression de `v2.0.0`, qui nécessite des permissions sur le dépôt).
- **2.0.1** — le ZIP 2.0.0 était incomplet (50 fichiers sur 62) parce que le workflow copiait les dossiers depuis une liste manuelle. Il utilise désormais `git archive`.
- **2.0.0** — première version avec mécanisme de secours (*failsafe*), `AI_MODE` et profil Docker.

---

## Mise à jour v2.2.9

Cette traduction est basée sur la version 2.2.3 conservée dans la sauvegarde locale. Les nouveautés 2.2.4–2.2.9 (installateur vérifié SHA-256/Authenticode, notifications Snort fail-closed via Tor, failsafe DNS tolérant, 55 règles Snort et 12 langues) sont détaillées dans [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
