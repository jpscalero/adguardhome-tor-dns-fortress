# Maître de feuille de route: DNS 2.2.10 → 5.0.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Principe directeur:**Aucune version n'est publiée par date ou par cosmétique Chaque étape n'avance que puisque**tous ses critères de sortie** ont un contrôle automatique CI et Suite (`scripts/test_fortress.ps1`) réel, sans sacrifier la stabilité ou promettre de fausses garanties chez [docs/LIMITS.md](LIMITS.fr.md).

## Situation actuelle (base de production `2.2.10`)

Le noyau actuel résout actuellement le plan DNS avec des garanties vérifiées:

-  **DNS blindé (`tor` / `speed` / `censorship` / `privacy`)**: AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 heure de RAM, `statistics` 24 h) relié au pont `doh-tor-bridge.js` (`User-Agent` Retraite *Pavage EDNS0* RFC 8467 à 128 B, RFC 1929 rotation `IsolateSOCKSAuth`, Primary Quad9 + sauvegarde Cloudflare) ou une **Unbound Retraite** (`127.0.0.1:5335`, anti-défaillance `private-address:`, `deny-any: yes`, pare-feu automatique et support Linux `--unbound-uid`).
- **Surveillance et secrets de Harden**: `CookieAuthentication 1` requis à Tor (`ControlPort 9051`, `NumEntryGuards 1`, `MaxCircuitDirtiness 600`), cryptage DPAPI `LocalMachine` en `config/.env` (`protect-env-secrets.ps1`), blocus anti-dépass DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` et IPS DoH en `443`, Chrome / Edge / Brave / Firefox sans DoH ou WebRTC direct, pichets sans regarder vers le haut dangereux `PATH` et conteneurs Docker durcis (`USER tor`, `cap_drop: ALL`, `read_only`).
- **A et une signalisation privée**: consultations avec Gemini, tunisées par Tor SOCKS5 (`AI_USE_TOR=1`, Fail-fermé), HMAC (`data/checked_domains.json`), quarantaine temporaire avec TTL (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), guérisseur de liste externe (`audit-filter-lists.ps1`) et générateur de larmes avec CSPRNG (`crypto.randomInt`) et distribution triangulaire.
- IDS **de l'hôte et de l'écran** sans friction: Snort 2.9.x Win64 en mode passif (`2.2.3`, 27 règles, service `SnortIDS`, alertes `ntfy` via Tor, rotation et reversion) et installation en double clic (`2.2.10`, `INSTALAR-TODO.cmd`, téléchargements officiels et assistance API AdGuard).
- **Chaîne d'approvisionnement vérifiée**: tous les GitHub Actions établis par SHA immuable, SLSA Provenance cryptographic atstation Reforms,**CodeQL**JS, détection AST des collisions `[switch]`, validation de sirène et**Suite 28** vérifications.

---

## Architecture évolutive environ 5.0.0

```mermaid
flowchart LR
    V22["v2.2.10<br/>DNS+Tor+DPAPI+Snort<br/>(Actuel)"] --> V23["v2.3.0<br/>Point de terminaison Windows +<br/>observabilité loopback"]
    V23 --> V24["v2.4.0<br/>SBOM + builds reproductibles +<br/>bac à sable CI + fuzzing"]
    V24 --> V30["v3.0.0<br/>Parité Linux systemd +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>Sharding multi-DoH +<br/>ODoH + post-quantique"]
    V35 --> V40["v4.0.0<br/>Killswitch noyau WFP +<br/>heure Tor + anti-forensique"]
    V40 --> V50["v5.0.0<br/>Arti en Rust + Vanguards +<br/>passerelle Hyper-V Whonix"]
```

---

## Résumé des versions jusqu'à 5.0.0

| Version | Pilier principal | Cible clé |
|---|---|---|
| **2.3.0** | endpoint Windows et visibilité sans télémètre | SMHNR, surveillance `hosts` / proxy, Portail de Causing, Panneau de Loopback, Pester |
| **2.4.0** | Chaîne d'approvisionnement contrôlée et essais extrêmes | SBOM CycloneDX, Schérecard, binaires GPG/SHA, flou, Sandbox CI |
| **3.0.0** | Parité Linux / Ruster et privilège minimum | `systemd`, VLAN / Unités ouvertes, `NT SERVICE`, comptes `AllSigned`, collecteur HMAC |
| **3.5.0** | Redistribué DNS et cryptographie post-quantique | Sciages multiopératoires, ODOH RFC 9230, épinglage SPKI, `X25519MLKEM768` |
| **4.0.0** | Killswitch à partir du noyau (PAM) et l'hôte anti-forensique complet | `default-deny` coupé en noyau, heure par Tor / NTS, sans `hiberfil.sys` / NCSI, randomisé MAC |
| **5.0.0**| Maximum des compartiments autonomes forteresse |**Arti** (Rust) + moteur `vanguards`, isolé Type de support Hyper-V Whonix, RAM-only, eBPF Linux, A 100% local |

---

## 2.3.0 - Windows et visibilité sans télémétrie (mineur)

Fermer les fuites natives que Windows lui-même apporte sur DNS et donner une visibilité locale 100% sans envoyer de télémétrie extérieure.

- [ ] ***Résolution intelligente de noms multi-maison (SMHNR)* et DNS** retour à `scripts/harden-network-protocols.ps1`: pour définir `DisableSmartNameResolution = 1` et `UseDomainNameDevolution = 0` avec une réversion complète via `-Undo`, en évitant les consultations parallèles silencieuses en dehors du chemin primaire alors qu'elles coexistent avec Wi-Fi, Ethernet, VPN ou Hyper-V.
- [ ] **Surveillance anti-`hosts` détournement, système Proxy et Firewall événements en temps réel**:
  - Pour détecter les modifications non autorisées dans `%SystemRoot%\System32\drivers\etc\hosts`, `ProxyEnable`, `AutoConfigURL` (PAC) et `WinHttpSettings`.
  - Subscrit de lumière de journal d'événements (IDs `4946` / `4947` / `4948` et changements d'état de service) pour restaurer les règles anti-évasion en quelques secondes au lieu d'attendre 10 minutes pour le Guardian.
- [ ] **Mode temporaire pour les causes (`scripts/captive-portal.ps1 -Minutes 5`)**: pause sécurisée pour être authentifié dans les réseaux d'hôtels, d'aéroports ou de trains avec les horaires requis de l'auto-réactivation (impossible d'oublier la forteresse ouverte) et purga clair de prises / cache à proximité.
- [ ] **Surveillance du dos de boucle sans télémétrie (`127.0.0.1` exclusivement)**:
  - `scripts/fortress-status.ps1` (`npm run status`): Résumé instantané de la latence `53` / `5336` / `9050`, statut secret DPAPI, règles de profil, dernier statut de l'audit AI Sentinel et filtre.
  - Panneau statique local HTML + JSON et Prométhée Exportateur Loopback optionnel (`METRICS_PORT` à `127.0.0.1`, jamais exposé au LAN).
- [ ] **Suite Pester + surveillance de la puissance**: Essais automatiques de `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor` / `privacy`), `-DryRun` et double exécution de `install_fortress.ps1` sans duplication des tâches et des règles.

**Critères de sortie (2.3.0):**SMHNR et proxy / hôtes surveillés à `test_fortress.ps1` (**32 / 32**), `captive-portal.ps1` testé avec fermeture automatique réelle, Panel / Prométhée vérifié uniquement à `127.0.0.1` et pester Suite Green en CI (`windows-latest`).

---

## 2.4.0 - Chaîne d'approvisionnement déclarée, intégration floue et réelle (mineur)

Étendre la confiance de l'origine des binaires externes à la reproduction et aux tests négatifs continus.

- [ ] **Unified cryptographic binaire (`scripts/bootstrap-binaries.ps1`)**télécharger et vérifier: une vérification officielle de la signalisation**GPG à Tor Project**(Tor Expert Bundle), `SHASUMS256.txt.sig` officielle**Node.js** et signé des hachages / signatures de collecteur pour AdGuard Home, Unbound et GoodbyeDPI (un arrêt en mode fermé en cas de panne).
- [ ] **SBOM CycloneDX + Reducibles**: générer `fortress-vX.Y.Z.sbom.json` à `release.yml`, emballer ZIP avec ordre et dates canoniques (`SOURCE_DATE_EPOCH`) pour la surveillance bit-a-bit `SHA256` et publier les deux artefacts avec SLSA Provenance atstation.
- [ ] **OpenSSF Scherecard + engagements et tags** signés: intégrer Scherecard dans CI avec la cible `>= 8.5`, document SSH / GPG flux de signature nécessaire pour les règles de maintenance et de protection à `main`.
- [ ] **Mise à feu de l'analyseur DNS et frappe RFC 8467**: Batterie automatisée (`fuzz-dns.js`) en libérant des milliers de paquets DNS malformés, tablettes cycliques pointant, longueurs de bordures et boucles corrompues SOCKS5 sur `doh-tor-bridge.js`.
- [ ] **Intégration isolée dans Windows Sandbox (`.wsb`) / VM de CI + STRIDE formal**:
  - Environnement `.wsb` Reducible qui exécute le cycle complet *installer → `test_fortress.ps1` → Désinstaller → vérifier l'état clair*.
  - Mettre à jour [docs/THREAT-MODEL.md](THREAT-MODEL.fr.md) avec la matrice formelle **STRIDE / LINDDUN** en reliant chaque menace directement à l'ID de test Suite.

**Critères de sortie (2.4.0):** zéro téléchargement sans contrôle cryptographique, Bricolage Reducible Building (`zip1.sha256 == zip2.sha256`), Fusing Without Crashes à `npm run test:fuzz` et SBOM signé attaché à la version.

---

## 3.0.0 - La parité réelle Linux, le privilège minimum et le code signé (major)

Transforme la forteresse en une plate-forme multi-système avec une stricte séparation des privilèges et une surveillance des performances natives.

- [ ] **parité native Linux (`systemd` sans Docker)**:
  - Services de durcissement (`DynamicUser=yes`, `ProtectSystem=strict`, `ProtectHome=yes`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, `SystemCallFilter=@system-service`) pour `fortress-doh-bridge`, `fortress-watchdog`, `fortress-failsafe`, `fortress-ai-guard` et `fortress-decoy`.
  - Support natif `systemd-resolved` (`DNSStubListener=no`) et intégration automatique avec `scripts/linux/nftables-fortress.sh` (`--tor-uid` et `--unbound-uid`).
- [ ] **Profile Gateway LAN / OpenWrit / Raspberry Pi**:
  - Retraite en tant que pare-feu réseau périmétral DNS local: capture transparente (port `DNAT` `53` à AdGuard Home à la passerelle) par VLAN (main, invité, IoT / Smart TV) empêchant les appareils fermés d'utiliser leur propre DNS.
- [ ] Comptes de services virtuels **dans Windows (`NT SERVICE\...`)**: supprimer le pont DoH, Decoy et Sentinel AI du `SYSTEM` ou de l'utilisateur interactif vers des comptes de services de privilèges minimums avec accès exclusif ACL au `data\` / `logs\`.
- [ ] Exécution **`AllSigned` + signé HMAC-DPAP**:
  - Générateur sécurisé de certificat de signature locale (`New-FortressSigningCert`) avec clé privée protégée par DPAPI / TPM non-export pour signer tous les `.ps1` en affichage et remplacer `-ExecutionPolicy Bypass` par `-ExecutionPolicy AllSigned` pour toutes les tâches programmées.
  - Remplacer `fortress.manifest.json` plat par un collecteur authentifié par **HMAC-SHA256** dont la clé de vie protégée à l'entrepôt local DPAPI / LSA, empêchant un malware de re-embodyer le collecteur après avoir changé de script.
- [ ] **Contrat unifié V3**: `fortress.config.json` Reportable Scheme / Stretched Automatic Migration Scheme entre versions sans perte de règles et de secrets.

**Critères de sortie (3.0.0):** Aucun processus auxiliaire ne fonctionne comme `SYSTEM` sans besoin, aucun script non signé sous les tâches programmées de Windows, parité fonctionnelle vérifiée à Ubuntu / Debian / OpenWrit et testé la migration automatique de `2.x`.

---

## 3.5.0 - Redistribution de l'anonimate DNS, de l'ODOH et de la cryptographie post-quantique (mineur)

Élimine le point d'observation unique en amont et protège les sessions DoH contre la capture et le déchiffrement quantiques futurs.

- [ ] **Partage multidéterministe Multi-résolution**: Retrait de chaque domaine en utilisant HMAC avec sel à un ensemble rotatif d'agents de résolution dans des juridictions indépendantes (Quad9, Mullvad, DNS.SB, Wikimedia, AdGuard et LibreDNS) utilisant des circuits Tor décomposés par le fournisseur afin que**n'ait pas de résolution unique** pour façonner toutes vos consultations.
- [ ] **Fermé DoH (OdoH - RFC 9230) au-dessus de Tor**: Support `doh-tor-bridge.js` pour le cryptage HpKE de bout en bout pour cibler passant par un relais OdoH différent (le relax voit le circuit Tor de sortie mais ne les consulte pas) La cible indique la consultation mais ne connaît pas le relais d'entrée et votre circuit).
- [ ] **Pinning SPKI cryptographique + TLS post quantique (`X25519MLKEM768`) Négociations**:
  - Remplir les empreintes SPKI SHA-256 (primaire + sauvegarde) de chaque DoH / ODOH en amont pour neutraliser les CA et les nœuds défectueux.
  - Nécessite un échange hybride post-quantum dès que la version Node / OpenSSL le supporte pour vaincre le modèle *"réparer maintenant, décrypter plus tard"*.
- [ ] **Protection de reliure au pont de cache DoH + avec un préréglage avec** Jitter:
  - Analyser chaque réponse binaire à `doh-tor-bridge.js` sous le profil `tor` et exclure les photos privées (`RFC1918`, `127.0.0.0/8`, `169.254.0.0/16`, `::1`, `fc00::/7`) retournées dans des domaines publics.
  - Ajouter la couche de cache légère adoucie sur le pont pour éviter de filtrer à la résolution amont la cadence exacte TTL du cache optimiste.
- [ ] **Réaliste DNS DIY de 2ème génération**: modèles d'activité par intervalle de temps (Reste nuit vs. Day Farms), des séquences corrélées (site web *+ sous-ressources réelles CDN +*) et des semences cryptographiques de machines persistantes pour supprimer les empreintes partagées par les utilisateurs du fort.

**Critères de sortie (3.5.0):** Unit Test RFC 9230 (OdoH) + SPKI pinning négatif (refus d'attestation modifié), anti-respiration vérifié au pont DoH et fournisseur multi- sans point de confiance unique.

---

## 4.0.0 - Isolement du réseau par le noyau (PAM), heure sûre et antiforensique (major)

Sécurisez l'ensemble du réseau autour du DNS à l'intérieur du noyau Windows et supprimez les canaux secondaires de fuite et de piste médico-légale.

- [ ] **Killswitch natif de Kernel Windows Filtering Platform (WFP)**:
  - Optionnel et réversible noyau / module PAM avec politique **`default-deny` Retrait**: bloque tout trafic hors de loopback mais `tor.exe` (ou `Unbound` explicitement `privacy`), port loopback `53` et une liste stricte d'applications signées ou autorisées.
  - Il empêche les navigateurs, la télémétrie ou les logiciels malveillants d'utiliser des photos littérales, un proxy intégré ou DoH dans des ports non standard sans passer par le tunnel autorisé.
- [ ] **Nombre d'heures sans levain (`sdwdate` / NTS ci-dessus Tor)**:
  - Retirer les consultations avec `time.windows.com` et synchroniser l'horloge (critique pour Tor et TLS / DNSSEC) en utilisant l'en-tête HTTPS moyen de `Date` cryptographique avec circuits Tor indépendants ou en utilisant **NTS (Network Time Security)** par route autorisée.
- [ ] **Network Sound Removal (`NCSI`) et le serrage anti-forensique complet**:
  - Passer **Windows NCSI** (`msftconnecttest.com` / `dns.msftncsi.com`) à un vérificateur passif ou local afin que Windows ne filtre pas chaque connexion Wi-Fi / câble avant de télécharger le navigateur.
  - Désactiver l'hibernation (`powercfg /hibernate off` - > supprime `hiberfil.sys` où la mémoire avec le fichier de requête est transformée en RAM), activer `ClearPageFileAtShutdown = 1`, le chiffrement BitLocker vérifié avec le protecteur TPM + pIN et vérifier la randomisation de **Mac par le réseau Wi-Fi** dans Suite.
- [ ] **Contrôle granulaire WebRTC / QUIC / HTTp3 et option locale TLS**:
  - Le raccourci STUN / TURN et QUIC UDP / 443 peuvent être configurés par navigateur / processus sans casser les appels vidéo autorisés ainsi que le paramètre DNS-upper-TLS (`853`) / DNS-upper HTTPS (`443`) avec CA locale en option pour les applications mobiles ou les navigateurs LAN.

**Critères de sortie (4.0.0): Capture** des paquets dans l'adaptateur physique (`pcap` / Network Monitor) montrant zéro clair DNS, NTP et NCSI périphériques avec PAM actif. audit anti-forensique sans fuite `hiberfil.sys` et RAM sur disque.

---

## 5.0.0 - Forteresse autonome maximale: Arti (Rust), Vanguards et passage hyper-V

Production architecturale visant à résister même aux engagements dans l'espace utilisateur du système hôte avec sécurité de la mémoire, compartimentalisation physique / virtuelle et autonomie totale sans nuage.

- [ ] Moteur d'essai moderne **à Rust (`Arti`) + protection `vanguards`**:
  - Migration modulaire de `tor.exe` (C) vers **Arti** (implémentation officielle à Rust mémoire-safe du projet Tor) avec isolement natif des circuits d'écoulement/application et protection de la couche `vanguards` contre les attaques temporaires de Sybil.
- [ ] **Passage comparatif Hyper-V / WSL2 Style Whonix (`Fortress-Gateway VM`)**:
  - Affichage automatique d'une pagaie Linux dédiée avec Tor / Arti + `nftables` + AdGuard Home et DoH / OdoH pont.
  - La machine de travail Windows ne se connecte qu'à un commutateur virtuel interne sans lien direct avec le routeur physique: Bien qu'un attaquant ou un navigateur commis passe à côté des règles locales de Windows, **physiquement n'a pas de chemin Internet en dehors de la passerelle VM Tor**.
- [ ] Profil **Amnesic RAM-Only (`Amnesic Profile`)**:
  - Capacité de lancer tous les composants d'état (cachés, `checked_domains`, `ai_quarantine`, configuration vivante, logs d'éphémère) dans un volume de RAM chiffré temporaire avec des textures zéro **à SSD / NVMe** et destruction cryptographique des clés éphémères tout en arrêtant l'ordinateur.
- [ ] **Isolation eBPF / LSM à Linux et local A Rye (Zero-Cloud)**:
  - Dans Linux, le filtre `eBPF` par *cgroup / UID* empêche l'exfiltration secrète de dNS / DoH / ICMP même pour les binaires manipulés.
  - Moteur de détection de balises DGA et C2 basé sur une inférence locale quantifiée (ONNX / Olama loopback, < 300 Mo RAM) et un rapport entropie / n-grams sans envoyer de métadonnées ou de hachages en dehors de la machine.
- [ ] **Comprehensive Certification v5.0 (60 + vérifications et audit indépendant)**:
  - Suite complète de surveillance en direct couvrant l'isolement Hyper-V, les politiques du PAM dans le noyau, Arti / vangardes, OdoH, épinglage SPKI, rotation MAC, temps anonyme, disque et intégrité HMAC-AllSigné.

**Critères de sortie (5.0.0):**Démonstration de résistance de contournement reductible à partir d'un processus utilisateur non privilégié et d'un navigateur dédié sous Hyper-V + compartiments PAM mémoire céro-disque en mode testé amnésique; 0 dépenses claires et dépendances cloud requises Suite**60 / 60** vert avec Windows et Linux.

---

## Idées évaluées et rejetées (ou énumérées par modèle)

- **Pour bloquer QUIC (`443/UDP`) globalement sans distinction de procédé / IP**: Dégrader YouTube, HTTP / 3 et les appels vidéo légitimes. Dans `2.2.x` Nous bloquez**`443/UDP` juste pour les photos DoH information publique** et `853/UDP` (DOQ) sélectionner la surveillance par application arrive à `4.0.0`.
- **Double VPN commercial sur Tor sans compartiments**: ajoute la latence et la surface de confiance centrale sans améliorer l'anonymat au circuit Tor 3-leapt.
- **Poignée DLL protégée du système (`ServiceDll` / `ipnathlp.dll.disabled`)**: Il viole les principes de [SECURITY.md](../SECURITY.fr.md) et conduit à des ruptures après Windows Update. L'arbitrage du port `53` est effectué exclusivement par configuration native (`IcsDnsEnabled = 0`) ou par compartimentation PAM/Hyper-V.
