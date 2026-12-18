# Qui ne protège PAS cette forteresse

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

Un document d'honnêteté technique. Si quelque chose te surprend ici, Readme te tient.
vendu plus que le logiciel peut donner. Chaque limite comprend l'atténuation
disponible aujourd'hui au dépôt.

## 1. La destination finale continue de vous voir

Tor cache votre IP du résolveur et des intermédiaires mais * *
Que vous soyez connecté vous identifie comme * *: login, cookies, empreintes digitales
navigateur, fuseau horaire, langue. Si vous entrez dans votre email avec Tor, l'email sait
qui vous êtes.

- Atténuation: `scripts/harden-browser-privacy.ps1` activé
`privacy.resistFingerprinting` dans Firefox (empreinte digitale uniforme, fuseau horaire)
UTC et langage à -US), isole les cookies et désactive WebRTC. Chrome / Bloc bord
cookies tiers. Néanmoins, **une session initiale vous identifie**: Utilisation
sans comptes pour la navigation et un profil différent pour le courrier.

## 2. Le résolveur DoH voit vos demandes (et `privacy` les expose à l'IAPA)

Le profil `tor` par défaut envoie le DNS à **Quad9 (`9.9.9.9` / `149.112.112.112`)**
avec dossier **Cloudflare (`1.1.1.1` / `1.0.0.1`)** par DoH via un pont local
et Tor (avec *EDNS0 pavage* RFC 8467 en 128 octets blocs sans en-tête)
`User-Agent` unique et la rotation `IsolateSOCKSAuth` configurable uniquement au Quad9 par
`DOH_UPSTREAMS` ou `--upstream`). Quad9 / Cloudfrare ne voit pas votre IP ou lien réel
de longues sessions faciles mais ils observent les domaines consultés
circuit. Le pont ne résout pas les noms en dehors de Tor et n'utilise pas de recul direct: Oui.
Il est à terre, le DNS est fermé.

- l'atténuation par une tierce partie DoH: Profil `privacy` avec * * Unbound récursif
ses propres * * (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`),
de la racine avec DNSSEC local et ne délègue à aucun fournisseur DoH.
Aussi `.onion` par `DNSPort` (sans tiers).
- **Engagement réel du profil `privacy`**: Unbound mène des consultations avec
la racine, TLD et faisant autorité directement par **`53/UDP` en clair (sans Tor)**,
pour que **votre IAPA et réseau intermédiaire puisse observer les noms consultés**
(partiellement atténuée par `qname-minimisation`) Si votre priorité est de se cacher
consultation avec votre IAPA, utilisez le profil **`tor`**. si votre priorité est d'éviter
Solutions DoH concentrées, utilisez **`privacy`**. Le changement est réversible.

## 3. La sentinelle AI envoie des domaines à Google (mode `full`)

`ai_dns_guard.js` Vérifiez l'API de Gemini pour confirmer si un domaine est
C'est mauvais. En mode `full` **le domaine suspect quitte l'équipement**. C'est lui.
plus grand engagement de conception et c'est pourquoi `AI_MODE` existe:

| Mode | Ce qui a été envoyé | Quand utiliser |
|---|---|---|
| `off` | Rien. | Confidentialité maximale heuristique locale seulement |
| `aggregate` (par défaut) | Hash avec sel d'apex, entropie et statistiques de balises | Voie quotidienne |
| `local` | Rien. décide d'un modèle local à `127.0.0.1:11434` (Olama) | Quiconque a GPU / RAM |
| `full` | Domaine complet | Dépuration ou détection maximale |

- Conduite pratique: chez le modèle `aggregate` ne peut pas voir le domaine aussi bien
Que le taux de réussite diminue. C'est compensé par les règles locales. avec `AI_USE_TOR=1`
(actif par défaut), les demandes de Gemini proviennent de Tor SOCKS5 (`9050`)
en mode *Fail-fermé* pour éviter d'exposer votre IP réel à Google et les secrets à
`config/.env` peut être encodé au repos avec `scripts/protect-env-secrets.ps1`
(Windows DPAPI).

## 4. DNSSEC dépend de l'amont

`enable_dnssec: true` fait de la marque AdGuard Home une mauvaise réponse
sans validation valide, mais la validation **est effectuée par** top resoler. Dans
Le profil `tor` valide Quad9 / CloudFlare; le pont envoie seulement le bit DO et
répond sans les toucher. Dans le profil `privacy`, Unbound valide DNSSEC
local de la racine. Essai comprenant: `dnssec-failed.org` doit être
rejeté.

## 5. Fumps que le fort ne contrôle pas

- **DoH propre navigateur**: Chrome, Edge et Firefox peuvent activer leur propre
DoH et sauter AdGuard. Atténuation à `scripts/harden-browser-doh.ps1`.
- Applications DNS intégrées ****: certains clients (jeux, VPN commercial,
certains logiciels de sécurité) résoudre indépendamment. Les règles du pare-feu
`53/UDP`, `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` et
`443` Port TCP / UDP directement à la résolution publique connue DoH
(`1.1.1.1`, `8.8.8.8`, `9.9.9.9`, `94.140.14.14`, etc.) mais ne couvrent pas
Services DoH inconnus après un proxy ou un domaine arbitraire à `443`.
- **IPv6**: avec `aaaa_disabled: true` sont évités fuite par AAAA au détriment de
rupture des services IPv6 seulement. Si la pile IPv6 est activée, le DNS IPv6 sera
pose à `::1` à des interfaces sans boucle avec IP; avec
`DisabledComponents=255` définit uniquement IPv4 et il n'y a pas d'adresse IPv6
peut être divulgué. Documenté à `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6. Lutte contre la latence et l'anonymat

Chaque consultation froide traverse trois sauts de Tor avant d'atteindre DoH. Mesure à
matériel effectif: 200-500 m froid, 2-3 m cache, `google 204` à 0,2-0,5 g. Oui.
Quelqu'un promet "Instantané et anonyme DNS", ils mentent à l'un d'eux.

## 7. Aucune protection contre un hôte engagé

S'il y a des logiciels malveillants avec des privilèges d'administrateur, **peut éteindre**
les règles et le service de veille pour chien, pare-feu: un administrateur a le dernier
C'est vrai. Cette forteresse protège le cap **DNS**, ne remplace pas un EDR.

- Atténuation mise en œuvre (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
`integrity-check.ps1`): ACL non lu, récupération automatique à partir de
services, veillez chien avec répétition toutes les 5 minutes, gardez toutes les 10 minutes,
Règles entrantes et manifeste SHA256 avec restauration. Prêt et clôture
voies insignifiantes; Il n'arrête pas un attaquant avec un contrôle complet du noyau.
- `scripts/harden-network-protocols.ps1` désactive LLMNR, NetBIOS sur TCP / IP,
WPAD et SMBv1: fermer le nom empoisonnement et le NTLM transmet au LAN.
Il ne protège pas si le routeur est engagé.
- **Surveillance passive avec snort ids (`scripts/setup-snort.ps1`)**: détecte
scans, accès SSH / RDP, DNS / DoT et trafic mDNS / LLMNR / WPAD à
Un adaptateur physique mais **fonctionne en mode passif IDS (alerte, ne bloque pas en ligne)**
au Wi-Fi sans moniteur *Mode*, firmware 802.11
d'autres équipements LAN et la circulation `127.0.0.1` circule par `\Device\NPF_Loopback`.
- Ce que le noyau apporte: La sentinelle détecte la DGA et la balise, et Failsafe
Gardez une chute de briser votre filet.

## 8. Effets indésirables connus

- `SharedAccess` désactivé (nécessaire au port libre 53) * * port de rupture
Point d'accès mobile Windows * *. Le basculement USB reste opérationnel.
- portails captifs (hôtels, aéroports, campus universitaire) et VPN
incompatible avec le blocus `:53` / *Kill-Switch* peut couper le réseau jusqu'à
Pause temporaire de la forteresse (tâches de surveillance + `scripts/failsafe-dns.ps1 -Restore`)
Vérifiez la procédure étape par étape à [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.fr.md#utilisation-dans-les-universités-les-lieux-de-travail-et-avec-vpn).
- Avec `safe_search` activé, les recherches sont fuites par la conception.

## 9. Champ d'application juridique

Ce logiciel empêche la censure et protège la vie privée des DNS. L'utilisation
et dans certains pays
les contrôles du réseau sont réglementés. Aucune garantie offerte: Voir `LICENSE`.
