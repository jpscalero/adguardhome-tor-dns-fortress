# 🏛️ Architecture de sécurité et de confidentialité multicouche

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Diagramme de flux de données

```mermaid
flowchart TD
    subgraph Host ["💻 Hôte local (Windows 11)"]
        Browser["🌐 Navigateur (Brave / Chrome / Firefox)"]
        Decoy["🎲 Bruit DNS leurre (decoy_dns.js)"]
        Apps["📦 Applications système"]

        Browser -->|Requête UDP/TCP 0 ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Jitter du trafic leurre 20-55 s| AGH
        Apps -->|Requête UDP/TCP 0 ms| AGH

        subgraph LocalDefense ["🧠 Modules de défense locale"]
            Centinela["🤖 Sentinelle IA (ai_dns_guard.js)<br/>• Entropie DGA de Shannon<br/>• Détection de balises C2<br/>• Injection de règles NXDOMAIN"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Scans Nmap, SSH, RDP<br/>• Fuites DNS/DoT, WPAD, mDNS"]
            Watchdog["🐕 Watchdog auto-réparant (watchdog.ps1)<br/>• Surveillance des services (Tor, AGH, GDPI, SnortIDS)<br/>• Arbitrage du port 53"]
            Cache["⚡ Cache RAM optimiste<br/>• 32 Mo de RAM (~100k entrées)<br/>• TTL optimiste 1 min - 24 h"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Surveille et répare automatiquement| AGH
        Watchdog -.->|Surveille et répare automatiquement| TorProxy
        Watchdog -.->|Surveille et répare automatiquement| GDPI
        Watchdog -.->|Surveille et répare automatiquement| Snort
        Snort -->|Alertes DPAPI via SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Couche anti-inspection (espace noyau)"]
        GDPI["⚡ GoodbyeDPI (WinDivert64.sys)<br/>• Segmentation TCP des paquets SNI<br/>• En-tête Host factice<br/>• Obfuscation SNI"]
    end

    subgraph AnonymityLayer ["🧅 Couche d'anonymisation (réseau Tor)"]
        DoHBridge["🔌 Pont DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Passerelle Tor SOCKS5 (127.0.0.1:9050)"]
        OnionDNS["🧅 Résolveur DNS natif Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Réseau externe (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 principal + Cloudflare secours via Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare)<br/>• EDNS0 Padding + DNSSEC validé"]
        OnionNet["🧅 Réseau Tor (services cachés .onion)"]
    end

    AGH -->|Boucle DNS 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Requêtes .onion| OnionDNS
    TorProxy -->|Tunnel chiffré à 3 sauts| Resolvers
    OnionDNS --> OnionNet
```

---

## Principes fondamentaux du design

### 1. Résistance aux fuites (politique zéro fuite)
* **EDNS Client Subnet (ECS) désactivé** : ni votre IP publique ni le sous-réseau de votre FAI ne sont transmis dans les en-têtes DNS aux serveurs de destination.
* **Blocage AAAA forcé** : dans les environnements où le fournisseur ou le VPN n'a pas de tunnel IPv6 complet, les requêtes IPv6 sont annulées tout de suite pour éviter un contournement des requêtes DNS non routées.
* **Refuse ANY** : les requêtes de type `ANY` sont refusées automatiquement pour empêcher l'amplification DNS et la reconnaissance de l'infrastructure.

### 2. Anonymisation par multi-saut
* Aucun résolveur DNS upstream ne connaît l'IP réelle de l'utilisateur. Tous les paquets DoH passent par le circuit Tor (3 sauts : Entry Guard -> Middle Relay -> Exit Relay).
* Les requêtes vers des serveurs suisses et autrichiens s'exécutent en mode **Parallèle compétitif** (`parallel`), en acceptant la réponse vérifiée cryptographiquement la plus rapide (DNSSEC).

### 3. Évasion de l'inspection profonde (anti-DPI)
* **GoodbyeDPI** travaille au niveau du paquet dans le noyau Windows via `WinDivert`. Il fragmente le handshake TLS initial et injecte des paquets SNI décalés pour neutraliser tout pare-feu d'État, d'entreprise ou de FAI qui tente d'enregistrer les requêtes ou de bloquer des sites.

### 4. Intelligence artificielle sentinelle et trafic leurre
* **`ai_dns_guard.js`** : inspecte en continu le journal des requêtes en mémoire. Il calcule l'entropie de Shannon pour détecter les domaines DGA (typiques des malwares) et analyse l'écart type des intervalles temporels pour neutraliser les beacons périodiques des chevaux de Troie C2.
* **`decoy_dns.js`** : envoie régulièrement des requêtes vers des domaines académiques, culturels et open source avec un jitter aléatoire pour contrer l'analyse des profils de navigation et la corrélation temporelle du trafic.

---

## Profil récursif propre (phase 5)

Le profil par défaut (`tor`) utilise un pont local pour qu'AdGuard Home n'ouvre
aucune connexion DNS directe :

```text
Application -> 127.0.0.1:53 (AdGuard Home)
            -> 127.0.0.1:5336 (doh-tor-bridge.js)
            -> 127.0.0.1:9050 (Tor SOCKS5)
            -> 9.9.9.9:443 (Quad9 DoH primaire) / 1.1.1.1:443 (secours)
```

* `http_proxy` ne couvre que le client HTTP d'AdGuard (listes, mises à jour) ;
  `dnsproxy` n'accepte pas `socks5://` dans les upstreams. C'est le pont qui
  parle à Tor ; AdGuard n'utilise que le loopback.
* Le pont valide le certificat TLS (`dns.quad9.net` / `cloudflare-dns.com`),
  transmet le bit DO, ajoute *EDNS0 Padding* RFC 8467 et ne résout aucun nom
  hors de Tor. `.onion` reste sur `127.0.0.1:5350`.
* Sans secours direct : si le pont tombe, le DNS échoue fermé. Le watchdog et la
  tâche `AdGuardHome_Fortress_DoHBridge` le relancent.

Le profil `privacy` ferme la dépendance à Quad9 :

```text
Application -> 127.0.0.1:53 (AdGuard Home)
            -> 127.0.0.1:5335 (Unbound récursif)
            -> racine DNS -> TLD -> autoritatif
```

* **Unbound** écoute uniquement en loopback, valide DNSSEC depuis la racine,
  applique la qname minimisation et n'écrit pas de journal des requêtes.
* **Sans tiers** : aucun résolveur intermédiaire ne voit le schéma ; seulement les
  serveurs autoritatifs de chaque domaine, ce qui fait partie de la résolution
  normale d'Internet.
* **Coût** : plus de latence à froid (plusieurs requêtes par nom nouveau) et
  dépendance à la sortie 53/UDP. Le cache d'AdGuard Home absorbe encore les
  requêtes répétées.
* **Commutation** : `scripts/apply-dns-profile.ps1` réécrit uniquement le bloc
  `FORTRESS-UPSTREAM`, valide avec `AdGuardHome.exe --check-config` et revient en
  arrière si quelque chose échoue. `-Profile tor` revient au pont DoH ;
  `-Profile privacy` utilise Unbound sur 5335.

## Couche anti-manipulation

La forteresse suppose que l'ordinateur peut être compromis par un malware
opportuniste, pas par un attaquant qui contrôle totalement le noyau :

| Contrôle | Script | Effet |
|---|---|---|
| ACL en lecture seule | `protect-fortress.ps1` | Les utilisateurs n'écrivent ni scripts, ni lanceurs, ni configuration |
| Récupération des services | `protect-fortress.ps1` | `sc failure` redémarre AdGuardHome, tor, GoodbyeDPI et unbound |
| Watchdog avec répétition | `install_fortress.ps1` | S'il est tué, le Planificateur le relance en ≤ 5 min |
| Gardien | `watchdog-guard.ps1` | Toutes les 10 min, répare heartbeat, services, règles et hashes |
| Intégrité | `integrity-check.ps1` | Manifeste SHA256 et copie de base restaurable |
| Pare-feu entrant | `protect-fortress.ps1` | Panneau, SOCKS, contrôle, DNSPort et Unbound fermés vers l'extérieur |

Aucun contrôle local n'arrête un administrateur malveillant avec accès physique ;
ils suppriment les voies triviales et laissent une trace dans `guard.log`.


## Durcissement réseau et Tor (2.1.0)

| Composant | Script | Fonction et garde-fous |
|---|---|---|
| Ponts Tor assistés | `scripts/tor-bridges.ps1` | Lit `ControlPort 9051` (migrable avec `-EnsureControl`) ou des échecs de sortie persistants (`firstFailureAt`) ; applique `snowflake`/`obfs4` seulement après `tor.exe --verify-config` et sauvegarde `.bak-bridges-*`. |
| Rotation vérifiée | `scripts/rotate-upstream.ps1` | Teste la résolution et le bit DNSSEC `AD` sur `5336`/`5350`/`5335` (limité à `5335` en `privacy`), valide les invariants YAML + `--check-config` et revient en arrière si le port `53` échoue. Opt-in (`UPSTREAM_ROTATION=1`). |
| Alertes externes opt-in | `scripts/fortress-alerts.ps1` | Envoie seulement machine, niveau, code, message fixe et heure UTC par `ntfy` (`https://` ou loopback) ou Telegram (TLS 1.2+), avec rate-limit `ALERT_MIN_INTERVAL`. Sans requêtes DNS. |
| Anti-fuite Linux | `scripts/linux/nftables-fortress.sh` | Table isolée `inet fortress` avec l'UID numérique de Tor (`--tor-uid N`), `--dry-run` et `--check` (`nft --check -f`), sans modifier `/etc/nftables.conf` automatiquement. |

## IDS réseau passif (Snort 2.9.x Win64)

Comme couche optionnelle de visibilité périmétrique sous Windows 11
(`scripts/setup-snort.ps1`), **Snort 2.9.x Win64** capture en mode passif sur
l'interface physique LAN via **Npcap** (`LoopbackSupport=1`), sans conflit avec
`WinDivert` (GoodbyeDPI) et sans toucher au port `53` :

- **Règles locales (`config/local.rules`, 27 règles `SID 1000001`–`1000081`)** :
  détectent l'accès à des domaines surveillés, les pings ICMP sur le LAN, les
  scans Nmap (SYN/FIN/XMAS/NULL/Payload), les tentatives SSH (`:22`) et RDP
  (`:3389`), les fuites DNS (`:53`) ou DoT (`:853`) hors d'AdGuard/Tor, le trafic
  de découverte locale (mDNS/LLMNR/NBT-NS) et les attaques WPAD.
- **Persistance et rotation** : service `SnortIDS` via NSSM
  (`AppDirectory=C:\Snort\bin`, dépendance `npcap`), supervisé par
  `watchdog.ps1` et tourné automatiquement avec `scripts/snort-logrotate.ps1`.
- **Notifications push privées (`scripts/snort-notify.ps1`)** : surveille
  `C:\Snort\log\alert.ids` comme compte de moindre privilège (`S-1-5-19`),
  protège l'URL/token `ntfy` à haute entropie avec **DPAPI** Windows
  (`C:\Snort\etc\notify.env`), nettoie les IP internes IPv4/IPv6, applique un
  *rate-limit* avec regroupement des rafales et envoie de préférence via Tor
  SOCKS5 (`127.0.0.1:9050`).
- **Vérification et retour arrière** : `COMPROBAR_SNORT.cmd` / `verify_snort.ps1`
  et `revert_snort.ps1` (détails dans
  [SNORT_WINDOWS_INTEGRATION.fr.md](../SNORT_WINDOWS_INTEGRATION.fr.md)).
