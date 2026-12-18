# Feuille de route principale : DNS Fortress 2.2.1 → 5.0.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Principe directeur :** aucune version n'est publiée selon une date calendaire ou pour des raisons esthétiques ; chaque jalon n'avance que lorsque **tous** ses critères de sortie disposent d'une vérification automatisée en CI et de contrôles réels dans `scripts/test_fortress.ps1`, sans sacrifier la stabilité ni surestimer les garanties documentées dans [docs/LIMITS.en.md](LIMITS.fr.md).

## État de référence actuel (`2.2.1` en production)

Le noyau actuel protège déjà le plan DNS avec des garanties vérifiées :

- **Pipeline DNS durci (`tor` / `speed` / `censorship` / `privacy`)** : AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` de 1 h en RAM uniquement, `statistics` de 24 h) relié à `doh-tor-bridge.js` (sans `User-Agent` statique, bourrage EDNS0 RFC 8467 de 128 o, rotation d'identifiants `IsolateSOCKSAuth` RFC 1929, Quad9 principal + secours Cloudflare) ou à un **Unbound récursif propre** (`127.0.0.1:5335`, `private-address:` anti-rebinding, `deny-any: yes`, synchronisation du pare-feu selon le profil et `--unbound-uid` sous Linux).
- **Contrôle et secrets protégés** : `CookieAuthentication 1` obligatoire sur le `ControlPort 9051` de Tor (`NumEntryGuards 1`, `MaxCircuitDirtiness 600`), chiffrement Windows DPAPI `LocalMachine` pour `config/.env` (`protect-env-secrets.ps1`), blocage sortant pour DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` et les IP DoH publiques sur `443`, politiques anti-DoH et WebRTC pour Chrome/Edge/Brave/Firefox, lanceurs immunisés contre le détournement de PATH, et conteneurs Docker durcis (`USER tor`, `cap_drop: ALL`, `read_only`).
- **Sentinelle IA et Leurre respectueux de la vie privée** : appels à l'API Gemini tunnelisés via Tor SOCKS5 (`AI_USE_TOR=1`, fail-closed), cache de domaines uniquement par HMAC (`data/checked_domains.json`), quarantaine bornée par TTL (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), auditeur de listes de filtres externes (`audit-filter-lists.ps1`) et générateur de leurres à gigue triangulaire par CSPRNG (`crypto.randomInt`).
- **Chaîne d'approvisionnement vérifiée** : toutes les GitHub Actions épinglées par SHA de commit immuable, attestations cryptographiques SLSA Provenance sur les releases, analyse JS **CodeQL**, vérificateur de collisions `[switch]` par AST, validateur Mermaid en CI et suite de **28 contrôles**.

---

## Architecture évolutive vers la 5.0.0

```mermaid
flowchart LR
    V22["v2.2.1<br/>Noyau DNS+Tor+DPAPI<br/>(Actuel)"] --> V23["v2.3.0<br/>Poste Windows +<br/>Observabilité Loopback"]
    V23 --> V24["v2.4.0<br/>Chaîne d'approvisionnement vérifiée +<br/>Sandbox CI + Fuzzing"]
    V24 --> V30["v3.0.0<br/>Parité Linux systemd +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>Sharding Multi-DoH +<br/>ODoH + Post-Quantique"]
    V35 --> V40["v4.0.0<br/>Killswitch noyau WFP +<br/>Temps Tor + Anti-Forensics"]
    V40 --> V50["v5.0.0<br/>Arti Rust + Vanguards +<br/>Passerelle Hyper-V Whonix"]
```

---

## Résumé des versions jusqu'à la 5.0.0

| Version | Pilier principal | Objectif clé |
|---|---|---|
| **2.3.0** | Durcissement du poste Windows et visibilité sans télémétrie | Blocage SMHNR, surveillance `hosts`/proxy/événements pare-feu, mode Portail Captif, tableau de bord loopback, Pester |
| **2.4.0** | Chaîne d'approvisionnement vérifiée et tests adversariaux | SBOM CycloneDX, OpenSSF Scorecard, binaires GPG/SHA, fuzzing DNS, Sandbox CI |
| **3.0.0** | Parité native Linux/Routeur et moindre privilège | Unités `systemd`, passerelle OpenWrt/VLAN, comptes `NT SERVICE`, `AllSigned`, manifeste HMAC |
| **3.5.0** | Anonymat DNS distribué et cryptographie post-quantique | Sharding multi-résolveurs, ODoH RFC 9230, épinglage SPKI, `X25519MLKEM768` |
| **4.0.0** | Killswitch au niveau du noyau (WFP) et anti-forensics complet de l'hôte | Sortie `default-deny` noyau, synchronisation horaire Tor/NTS, suppression `hiberfil.sys`/NCSI, randomisation MAC |
| **5.0.0** | Forteresse autonome compartimentée maximale | **Arti** (Rust) + `vanguards`, VM passerelle Tor Hyper-V de type Whonix, mode amnésique RAM uniquement, eBPF Linux, IA 100 % locale |

---

## 2.3.0 — Durcissement du poste Windows et observabilité sans télémétrie (mineure)

Colmate les fuites natives de Windows autour de la couche DNS et expose une visibilité 100 % locale sans aucune télémétrie sortante.

- [ ] **Désactiver Windows *Smart Multi-Homed Name Resolution (SMHNR)* et la dévolution DNS** dans `scripts/harden-network-protocols.ps1` : imposer `DisableSmartNameResolution = 1` et `UseDomainNameDevolution = 0` avec restauration complète via `-Undo`, mettant fin aux requêtes parallèles hors bande sur les interfaces Wi-Fi/Ethernet/VPN/Hyper-V.
- [ ] **Surveillance anti-détournement pour `hosts`, proxy système/PAC et événements pare-feu en temps réel** :
  - Surveiller `%SystemRoot%\System32\drivers\etc\hosts`, `ProxyEnable`, `AutoConfigURL` (PAC) et `WinHttpSettings` contre toute altération silencieuse en dehors d'AdGuard Home.
  - Abonnement au journal d'événements (`4946`/`4947`/`4948` et événements d'état de service) rétablissant les contrôles anti-fuite en quelques secondes au lieu d'attendre jusqu'à 10 minutes la tâche de garde.
- [ ] **Mode Portail Captif temporisé (`scripts/captive-portal.ps1 -Minutes 5`)** : contournement temporaire sûr pour se connecter aux Wi-Fi d'hôtel ou d'aéroport avec minuterie stricte de reverrouillage automatique obligatoire (impossible à oublier ouvert) et vidage propre des sockets/caches au réarmement.
- [ ] **Observabilité loopback uniquement (`127.0.0.1` strictement)** :
  - `scripts/fortress-status.ps1` (`npm run status`) : vue instantanée de la latence `53`/`5336`/`9050`, de l'état des secrets DPAPI, de l'état du pare-feu par profil, du résumé de quarantaine IA et de l'audit des listes de filtres.
  - Tableau de bord statique HTML+JSON et exportateur Prometheus loopback optionnel (`METRICS_PORT` lié strictement à `127.0.0.1`).
- [ ] **Suite de tests Pester et idempotence de l'installateur** : tests CI automatisés pour `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor`/`privacy`), `-DryRun`, et exécutions consécutives de `install_fortress.ps1` vérifiant l'absence totale de tâches ou règles en double.

**Critères de sortie (2.3.0) :** SMHNR et proxy/hosts vérifiés dans `test_fortress.ps1` (**32/32**), réarmement automatique de `captive-portal.ps1` testé, tableau de bord et métriques liés uniquement à `127.0.0.1`, et suite Pester au vert en CI (`windows-latest`).

---

## 2.4.0 — Chaîne d'approvisionnement vérifiée, fuzzing et intégration Sandbox (mineure)

Étend la confiance d'origine des binaires tiers grâce à un empaquetage déterministe et un fuzzing adversarial continu.

- [ ] **Bootstrappeur cryptographique de binaires (`scripts/bootstrap-binaries.ps1`)** : vérification automatisée de la **signature GPG du Tor Project** (Tor Expert Bundle), vérification de **`SHASUMS256.txt.sig` de Node.js**, et empreintes signées épinglées pour AdGuard Home, Unbound et GoodbyeDPI (fail-closed au moindre écart).
- [ ] **SBOM CycloneDX + Builds reproductibles déterministes** : émettre `fortress-vX.Y.Z.sbom.json` dans `release.yml`, construire des archives ZIP déterministes avec horodatages normalisés (`SOURCE_DATE_EPOCH`) et ordre canonique, et publier avec attestations SLSA Provenance.
- [ ] **OpenSSF Scorecard + commits/tags signés** : intégrer Scorecard en CI (objectif `>= 8.5`), imposer un workflow de tags/commits Git signés et des règles de protection de la branche `main`.
- [ ] **Fuzzer d'analyseur DNS et de bourrage RFC 8467** : suite de fuzzing continue (`fuzz-dns.js`) pilonnant `doh-tor-bridge.js` avec des en-têtes DNS malformés, des pointeurs de compression cycliques, des longueurs limites et des trames SOCKS5 corrompues.
- [ ] **Intégration bout en bout Windows Sandbox (`.wsb`) / VM CI + STRIDE/LINDDUN formel** :
  - Environnement `.wsb` reproductible exécutant *installation → `test_fortress.ps1` → désinstallation → vérification d'état propre*.
  - Mettre à niveau [docs/THREAT-MODEL.en.md](THREAT-MODEL.fr.md) avec une matrice formelle **STRIDE / LINDDUN** reliant chaque menace à son identifiant de contrôle automatisé.

**Critères de sortie (2.4.0) :** zéro téléchargement de binaire non vérifié, ZIP reproductible vérifié en CI (`zip1.sha256 == zip2.sha256`), `npm run test:fuzz` sans crash, et SBOM signé joint aux Releases.

---

## 3.0.0 — Parité native Linux, moindre privilège et signature de code (majeure)

Fait évoluer la forteresse vers une plateforme multi-OS dotée d'une séparation stricte des privilèges et d'une exécution obligatoire de scripts signés.

- [ ] **Parité native Linux (`systemd`, sans Docker requis)** :
  - Unités isolées (`DynamicUser=yes`, `ProtectSystem=strict`, `ProtectHome=yes`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, `SystemCallFilter=@system-service`) pour `fortress-doh-bridge`, `fortress-watchdog`, `fortress-failsafe`, `fortress-ai-guard` et `fortress-decoy`.
  - Arbitrage natif de `systemd-resolved` (`DNSStubListener=no`) et intégration étroite avec `scripts/linux/nftables-fortress.sh` (`--tor-uid` et `--unbound-uid`).
- [ ] **Profil passerelle LAN / OpenWrt / Raspberry Pi** :
  - Déploiement en pare-feu DNS de bordure pour réseaux domestiques/d'entreprise : `DNAT` transparent sur le port `53` entre les VLAN invités/IoT/principaux afin que les appareils fermés (Smart TV, téléphones, consoles) ne puissent pas contourner le filtrage.
- [ ] **Comptes de service virtuels Windows (`NT SERVICE\...`)** : sortir le pont DoH, le Leurre et la Sentinelle IA de `SYSTEM`/jetons utilisateur interactifs vers des SID de service étroitement restreints avec ACL de moindre privilège sur `data\` et `logs\`.
- [ ] **Exécution `AllSigned` + manifeste signé HMAC-DPAPI** :
  - Provisionnement de certificat local de signature de code (`New-FortressSigningCert` avec clé privée DPAPI/TPM non exportable) pour signer les fichiers `.ps1` déployés et remplacer `-ExecutionPolicy Bypass` par `-ExecutionPolicy AllSigned` dans toutes les tâches planifiées.
  - Authentifier `fortress.manifest.json` avec une clé **HMAC-SHA256 protégée par DPAPI** afin que même un processus administrateur opportuniste ne puisse pas recalculer l'empreinte de scripts altérés sans être détecté.
- [ ] **Schéma déclaratif unifié v3** : contrat versionné `fortress.config.json` permettant des mises à niveau sans perte entre Windows et Linux.

**Critères de sortie (3.0.0) :** les démons auxiliaires ne s'exécutent jamais inutilement sous `SYSTEM`, zéro tâche `.ps1` non signée dans le Planificateur Windows, déploiements Linux/OpenWrt vérifiés et migration sans perte depuis la `2.x`.

---

## 3.5.0 — Anonymat DNS distribué, ODoH et cryptographie post-quantique (mineure)

Élimine tout observateur amont unique et protège les sessions DoH contre le futur déchiffrement quantique.

- [ ] **Sharding déterministe multi-résolveurs** : répartir les domaines de manière cohérente via HMAC salé entre plusieurs juridictions indépendantes (Quad9 Suisse, Mullvad Suède, DNS.SB Allemagne, Wikimedia, AdGuard, LibreDNS) sur des circuits Tor disjoints afin qu'**aucun fournisseur DoH unique** ne voie jamais le profil de navigation complet.
- [ ] **Oblivious DoH (ODoH — RFC 9230) sur Tor** : requêtes DNS chiffrées de bout en bout par HPKE dans `doh-tor-bridge.js`, routées via des serveurs relais et cibles ODoH distincts (le relais ne voit que le nœud de sortie Tor sans la requête ; la cible ne voit que la requête sans lien avec l'origine ou le circuit).
- [ ] **Épinglage cryptographique SPKI + TLS hybride post-quantique (`X25519MLKEM768`)** :
  - Épingler les empreintes SPKI SHA-256 principale et de secours par serveur amont pour bloquer les autorités de certification malveillantes ou les nœuds de sortie Tor compromis.
  - Privilégier l'échange de clés hybride post-quantique partout où Node/OpenSSL le prend en charge contre la menace *« récolter maintenant, déchiffrer plus tard »*.
- [ ] **Anti-rebinding au niveau du pont + cache TTL découplé à gigue** : rejeter les IP privées RFC1918/ULA renvoyées pour des domaines publics même en mode `tor`, et lisser les délais de rafraîchissement optimiste du cache au niveau du pont.
- [ ] **Leurre réaliste de 2e génération** : courbes d'activité diurnes, rafales réalistes (*domaine de page + sous-ressources CDN réelles*) et amorçage cryptographique du PRNG par installation afin que chaque nœud forteresse émette une signature de trafic distincte.

**Critères de sortie (3.5.0) :** tests automatisés ODoH RFC 9230 et tests négatifs d'épinglage SPKI, anti-rebinding du pont vérifié, et sharding multi-fournisseurs sans aucune visibilité d'un fournisseur unique.

---

## 4.0.0 — Isolation réseau au niveau noyau (WFP), temps Tor et anti-forensics (majeure)

Verrouille l'ensemble de la pile réseau à l'intérieur du noyau Windows et ferme les canaux auxiliaires ainsi que les vecteurs de persistance forensique.

- [ ] **Killswitch au niveau noyau Windows Filtering Platform (WFP)** :
  - Politique sortante WFP réversible et activable à la demande en **`default-deny`** : rejette tout trafic sortant non-loopback excepté `tor.exe` (ou `Unbound` explicitement délimité en mode `privacy`), le DNS loopback (`53`), et une liste d'autorisation explicite d'applications signées.
  - Empêche les navigateurs, la télémétrie ou les malwares de s'échapper via des IP littérales, des proxys embarqués ou des ports DoH non standard.
- [ ] **Synchronisation horaire anonyme sans fuite (`sdwdate` / NTS sur Tor)** :
  - Désactiver la synchronisation en clair `time.windows.com` et dériver l'heure de confiance (critique pour Tor/TLS/DNSSEC) à partir de la médiane des en-têtes HTTPS `Date` sur des circuits Tor disjoints ou via **Network Time Security (NTS)** authentifié.
- [ ] **Suppression de la télémétrie NCSI et anti-forensics complet de l'hôte** :
  - Basculer les sondes Windows **NCSI** (`msftconnecttest.com`) en mode passif/local afin que les cartes réseau n'émettent jamais de balise à la connexion.
  - Désactiver l'hibernation (`hiberfil.sys` contient des instantanés de la RAM incluant le journal de requêtes en mémoire), activer `ClearPageFileAtShutdown = 1`, vérifier l'état TPM+PIN BitLocker, et vérifier la **randomisation MAC Wi-Fi** par SSID dans la suite de tests.
- [ ] **Contrôle WebRTC / QUIC par processus et serveur DoT/DoH interne optionnel** : protections granulaires contre les fuites WebRTC/QUIC et point de terminaison local optionnel DoT (`853`) / DoH (`443`) signé par une CA locale pour les clients mobiles modernes du LAN.

**Critères de sortie (4.0.0) :** la capture de paquets sur la carte réseau physique prouve zéro trame DNS, NTP ou NCSI en clair hors Tor avec WFP activé ; absence vérifiée de `hiberfil.sys` et d'artefacts forensiques sur disque.

---

## 5.0.0 — Forteresse autonome maximale : Arti (Rust), Vanguards et passerelle Hyper-V de type Whonix (majeure)

Aboutissement architectural conçu pour résister même à une compromission de l'espace utilisateur sur le poste hôte, combinant sûreté mémoire, compartimentation physique/virtuelle et autonomie sans cloud.

- [ ] **Moteur Tor Rust nouvelle génération (`Arti`) + `vanguards`** :
  - Migration modulaire depuis `tor.exe` en C vers le démon Rust à mémoire sûre **Arti** du Tor Project avec isolation native des flux et défense de couche circuit `vanguards` contre la découverte de gardes et les attaques Sybil temporelles.
- [ ] **Passerelle Tor Hyper-V / WSL2 compartimentée (`Fortress-Gateway VM`, modèle Whonix)** :
  - Micro-VM Linux automatisée servant de passerelle et isolant Tor/Arti + `nftables` + AdGuard Home + pont DoH/ODoH.
  - Le poste Windows se raccorde exclusivement à un commutateur virtuel interne **sans aucune route vers Internet sur carte réseau physique** : même si un malware ou un navigateur compromis contourne les contrôles locaux de Windows, il est physiquement dépourvu de tout chemin réseau contournant la VM passerelle Tor.
- [ ] **Profil amnésique éphémère en RAM uniquement (`Amnesic Profile`)** :
  - Exécute les caches, `checked_domains`, `ai_quarantine`, la configuration d'exécution et les journaux entièrement dans un volume RAMDisk chiffré avec **zéro écriture SSD/NVMe** et mise à zéro cryptographique des clés à l'extinction.
- [ ] **Application Linux eBPF / LSM + Sentinelle IA locale sans cloud** :
  - Filtres noyau `eBPF` par cgroup/UID bloquant l'exfiltration clandestine DNS/DoH/ICMP sous Linux même depuis des binaires utilisateur compromis.
  - Moteur de détection DGA et balises C2 entièrement hors ligne exécutant une inférence locale quantifiée (ONNX / Ollama loopback < 300 Mo de RAM) sans aucune transmission externe de métadonnées ni d'empreintes.
- [ ] **Suite complète de certification v5.0 (60+ contrôles + audit externe)** :
  - Audit en conditions réelles de bout en bout couvrant l'isolation Hyper-V, la politique noyau WFP, Arti/vanguards, ODoH, l'épinglage SPKI, la randomisation MAC, la synchronisation horaire Tor, zéro écriture disque et l'intégrité `AllSigned` + HMAC.

**Critères de sortie (5.0.0) :** résistance reproductible au contournement face aux processus hôtes non privilégiés et aux navigateurs compromis sous isolation Hyper-V + WFP ; vérification de l'absence d'écriture disque en mode amnésique ; zéro appel externe en clair ni appel cloud obligatoire ; suite **60/60** au vert sur Windows et Linux.

---

## Idées évaluées et écartées (ou strictement circonscrites)

- **Blocage global inconditionnel du `443/UDP` (tout QUIC)** : casse YouTube, HTTP/3 et les visioconférences légitimes. Depuis la `2.2.x`, **`443/UDP` est bloqué strictement pour les IP DoH publiques connues** en parallèle de `853/UDP` (DoQ) ; la politique QUIC par application arrive en `4.0.0`.
- **Double VPN commercial sur Tor sans compartimentation** : augmente la latence et introduit un point de confiance centralisé sans améliorer l'anonymat par rapport aux circuits Tor à 3 sauts.
- **Mutation des mappages de DLL système Windows protégées (`ServiceDll` / `ipnathlp.dll.disabled`)** : enfreint [SECURITY.en.md](../SECURITY.en.md) et casse lors des mises à jour Windows. L'arbitrage du port `53` utilise strictement les paramètres DNS natifs de `SharedAccess` (`IcsDnsEnabled = 0`) ou la compartimentation WFP/Hyper-V.

---

## Mise à jour v2.2.9

Cette traduction est basée sur la version 2.2.3 conservée dans la sauvegarde locale. Les nouveautés 2.2.4–2.2.9 (installateur vérifié SHA-256/Authenticode, notifications Snort fail-closed via Tor, failsafe DNS tolérant, 55 règles Snort et 12 langues) sont détaillées dans [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
