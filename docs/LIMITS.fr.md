# Ce que cette forteresse NE protège PAS

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

Document d'honnêteté technique. Si quelque chose ici vous surprend, le README
vous a vendu plus que ce que le logiciel peut donner. Chaque limite indique
l'atténuation disponible aujourd'hui dans le dépôt.

## 1. La destination finale vous voit toujours

Tor cache votre IP au résolveur et aux nœuds intermédiaires, mais **le site
auquel vous vous connectez vous identifie quand même** : session ouverte,
cookies, empreinte du navigateur, fuseau horaire, langue. Si vous ouvrez votre
messagerie avec Tor, la messagerie sait qui vous êtes.

- Atténuation : `scripts/harden-browser-privacy.ps1` active
  `privacy.resistFingerprinting` dans Firefox (empreinte uniforme, fuseau UTC et
  langue en-US), isole les cookies et désactive WebRTC ; Chrome/Edge bloquent les
  cookies tiers. Malgré cela, **une session ouverte vous identifie** : utilisez
  un profil sans compte pour naviguer et un autre pour la messagerie.

## 2. Le résolveur DoH voit vos requêtes (et `privacy` les expose au FAI)

Le profil par défaut `tor` envoie le DNS à **Quad9 (`9.9.9.9`/`149.112.112.112`)**
avec **Cloudflare (`1.1.1.1`/`1.0.0.1`)** en secours, en DoH via le pont local et
Tor (*EDNS0 Padding* RFC 8467 par blocs de 128 octets, sans en-tête
`User-Agent` unique et rotation `IsolateSOCKSAuth` ; configurable vers Quad9 seul
via `DOH_UPSTREAMS` ou `--upstream`). Quad9/Cloudflare ne voient pas votre IP
réelle et ne relient pas facilement de longues sessions, mais ils voient les
domaines consultés sur ce circuit. Le pont ne résout pas de noms hors de Tor et
n'utilise pas de secours direct : s'il tombe, le DNS échoue fermé.

- Atténuation contre les tiers DoH : profil `privacy` avec **Unbound récursif
  propre** (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`), qui
  résout depuis la racine avec DNSSEC local et ne délègue à aucun fournisseur
  DoH. Aussi `.onion` par `DNSPort` (sans tiers).
- **Compromis réel du profil `privacy`** : Unbound fait les requêtes vers la
  racine, les TLD et les autoritatifs directement en **`53/UDP` en clair (sans
  Tor)**, donc **votre FAI et le réseau intermédiaire peuvent voir les noms
  consultés** (atténué en partie par `qname-minimisation`). Si votre priorité est
  de cacher les requêtes à votre FAI, utilisez le profil **`tor`** ; si votre
  priorité est d'éviter des résolveurs DoH concentrés, utilisez **`privacy`**. Le
  changement est réversible.

## 3. La sentinelle AI envoie des domaines à Google (mode `full`)

`ai_dns_guard.js` interroge l'API Gemini pour confirmer si un domaine est
malveillant. En mode `full`, **le domaine suspect quitte l'ordinateur**. C'est le
plus gros compromis du design, d'où l'existence de `AI_MODE` :

| Mode | Ce qui est envoyé | Quand l'utiliser |
|---|---|---|
| `off` | Rien | Confidentialité maximale ; seulement les heuristiques locales |
| `aggregate` (par défaut) | Hash salé de l'apex, entropie et statistiques de beacon | Usage quotidien |
| `local` | Rien ; un modèle local décide sur `127.0.0.1:11434` (Ollama) | Ceux qui ont GPU/RAM |
| `full` | Domaine complet | Débogage ou détection maximale |

- Conséquence pratique : en `aggregate`, le modèle ne peut pas voir le domaine,
  donc le taux de réussite baisse. On compense avec des règles locales. Avec
  `AI_USE_TOR=1` (actif par défaut), les appels à Gemini sortent par Tor SOCKS5
  (`9050`) en mode *fail-closed* pour ne pas exposer votre IP réelle à Google, et
  les secrets de `config/.env` peuvent être chiffrés au repos avec
  `scripts/protect-env-secrets.ps1` (Windows DPAPI).

## 4. DNSSEC dépend de l'upstream

`enable_dnssec: true` fait qu'AdGuard Home marque comme échouées les réponses
sans validation valide, mais **la validation est faite par le résolveur du
dessus**. Dans le profil `tor`, Quad9/Cloudflare valident ; le pont renvoie
seulement le bit DO et les réponses sans les modifier. Dans le profil `privacy`,
Unbound valide DNSSEC localement depuis la racine. Vérification incluse :
`dnssec-failed.org` doit être refusé.

## 5. Fuites que la forteresse ne contrôle pas

- **DoH propre au navigateur** : Chrome, Edge et Firefox peuvent activer leur
  propre DoH et contourner AdGuard. Atténuation dans
  `scripts/harden-browser-doh.ps1`.
- **Applications avec DNS intégré** : certains clients (jeux, VPN commerciaux,
  certains logiciels de sécurité) résolvent eux-mêmes. Les règles de pare-feu
  bloquent `53/UDP`, `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` et le
  port `443` TCP/UDP direct vers des résolveurs DoH publics connus (`1.1.1.1`,
  `8.8.8.8`, `9.9.9.9`, `94.140.14.14`, etc.), mais elles ne couvrent pas les
  services DoH inconnus derrière un proxy ou un domaine arbitraire en `443`.
- **IPv6** : avec `aaaa_disabled: true`, les fuites par AAAA sont évitées, au
  prix de casser les services IPv6-only. Si la pile IPv6 est active, le DNS IPv6
  est fixé à `::1` sur les interfaces non-loopback avec IP ; avec
  `DisabledComponents=255`, seul IPv4 est configuré et aucune adresse IPv6 ne
  peut fuir. Documenté dans `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6. Latence et anonymat se disputent

Chaque requête froide traverse trois sauts Tor avant d'arriver au DoH. Mesuré sur
un vrai ordinateur : 200-500 ms à froid, 2-3 ms en cache, `google 204` en
0,2-0,5 s. Si quelqu'un promet un « DNS instantané et anonyme », il ment sur l'un
des deux.

## 7. Il n'y a pas de protection contre un hôte compromis

S'il y a un malware avec des privilèges d'administrateur, **il peut** désactiver
le watchdog, les règles de pare-feu et le service : un administrateur a le
dernier mot. Cette forteresse protège la **couche DNS**, elle ne remplace pas un
EDR.

- Atténuation implémentée (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
  `integrity-check.ps1`) : ACL en lecture seule, récupération automatique des
  services, watchdog répété toutes les 5 minutes, gardien toutes les 10 minutes,
  règles entrantes et manifeste SHA256 avec restauration. Cela augmente le coût
  et ferme les voies triviales ; cela n'arrête pas un attaquant qui contrôle
  totalement le noyau.
- `scripts/harden-network-protocols.ps1` désactive LLMNR, NetBIOS sur TCP/IP,
  WPAD et SMBv1 : cela ferme l'empoisonnement de noms et le relais NTLM sur le
  LAN. Cela ne protège pas si le routeur est compromis.
- **Inspection passive avec Snort IDS (`scripts/setup-snort.ps1`)** : détecte les
  scans, les accès SSH/RDP, les fuites DNS/DoT et le trafic mDNS/LLMNR/WPAD sur
  l'adaptateur physique, mais **fonctionne en mode IDS passif (alerte, ne bloque
  pas en ligne)** ; en Wi-Fi sans *Monitor Mode*, le firmware 802.11 jette le
  trafic unicast entre autres ordinateurs du LAN, et le trafic `127.0.0.1`
  circule par `\Device\NPF_Loopback`.
- Ce que le noyau apporte : la sentinelle détecte DGA et beaconing, et le
  failsafe évite qu'une panne vous laisse sans réseau.

## 8. Effets secondaires connus

- `SharedAccess` désactivé (nécessaire pour libérer le port 53) **casse le point
  d'accès mobile de Windows**. Le partage USB continue de fonctionner.
- Les portails captifs (hôtels, aéroports, campus universitaires) et les VPN
  incompatibles avec le blocage `:53` / le *Kill-Switch* peuvent couper le réseau
  jusqu'à une pause temporaire de la forteresse (tâches de supervision +
  `scripts/failsafe-dns.ps1 -Restore`) ; voir la procédure pas à pas dans
  [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.fr.md#utilisation-de-the-fortress-dans-les-universités-les-entreprises-et-avec-un-vpn).
- Avec `safe_search` actif, les recherches sortent filtrées par conception.

## 9. Cadre légal

Ce logiciel évite la censure et protège la confidentialité DNS. L'usage qui en
est fait est la responsabilité de celui qui l'installe, et dans certains pays le
contournement de contrôles réseau est réglementé. Aucune garantie n'est offerte :
voir `LICENSE`.
