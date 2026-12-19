# Profil Docker (Linux)

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

Cœur de la forteresse sous Linux : **AdGuard Home + pont DoH/HTTP2 + Tor**, avec le DNS et le
panneau accessibles **uniquement depuis `127.0.0.1` de l'hôte**.

## Démarrage

```bash
cd docker
docker compose up -d --build
```

- Panneau : <http://127.0.0.1:3000>.

> **Avant le premier démarrage, crée l'administrateur.** Avec `users: []`,
> AdGuard Home **désactive l'authentification** (c'est ce que répond
> `--check-config`), donc le panneau reste sans connexion. Il n'écoute que sur
> `127.0.0.1`, mais ferme-le quand même :
>
> ```bash
> htpasswd -bnBC 10 "" "ton_mot_de_passe" | tr -d ':\n'
> # colle le hash dans docker/AdGuardHome.yaml -> users: - name: admin / password: '...'
> ```
>
> Le dépôt n'inclut aucune credential par défaut, volontairement.
- DNS : `127.0.0.1:53` (UDP et TCP).

## Pourquoi `0.0.0.0` à l'intérieur et `127.0.0.1` à l'extérieur

Ce sont deux couches différentes, et les confondre est l'erreur classique :

| Couche | Ce qu'elle fait | Valeur |
|---|---|---|
| Dans le conteneur | AdGuard écoute sur toutes ses interfaces pour que le port publié arrive | `http.address: 0.0.0.0:3000`, `bind_hosts: [0.0.0.0]` |
| Sur l'hôte | Docker publie le port uniquement sur loopback | `127.0.0.1:3000:3000`, `127.0.0.1:53:53/udp` |

S'il écoutait sur `127.0.0.1` à l'intérieur, le trafic relayé par Docker
entrerait par l'interface du conteneur (`eth0`) et personne ne répondrait : le
panneau et le DNS resteraient muets. Et si le mappage de l'hôte était
`0.0.0.0:53`, tu servirais du DNS à tout le réseau sans le vouloir.

C'est pourquoi ce profil utilise `docker/AdGuardHome.yaml` (avec `0.0.0.0` +
`tor:9050`) et **pas** `config/AdGuardHome.template.yaml`, qui est celui de

Ce profil utilise donc `docker/AdGuardHome.yaml` en partageant l'espace de noms réseau (`network_mode: "service:tor"`) avec `doh-bridge` (`127.0.0.1:5336` -> `127.0.0.1:9050`), ce qui garantit zéro fuite DNS hors de Tor avec `fallback_dns: []`.
Windows et écoute sur loopback.

## Différences avec l'installation Windows

| Composant | Windows | Docker/Linux |
|---|---|---|
| AdGuard Home + DoH sur Tor | Oui | Oui |
| DNSSEC | Oui | Oui |
| `.onion` via DNSPort | `127.0.0.1:5350` | `tor:5350` |
| Watchdog auto-réparateur | Oui | Non (`restart: unless-stopped`) |
| Failsafe réseau | Oui | Non (healthchecks + `restart`) |
| Sentinelle AI / leurre | Oui | Non implémenté |
| GoodbyeDPI | Oui | Ne s'applique pas |

## Notes

- Le proxy est configuré avec `http_proxy: socks5://tor:9050` ; le nom `tor`
  est résolu par le réseau interne de Docker. `127.0.0.1:9050` **ne**
  fonctionnerait **pas** ici : dans ce conteneur, ce serait AdGuard lui-même.
- `AdGuardHome.yaml` est monté en écriture parce qu'AdGuard enregistre les
  changements de configuration à la volée (filtres, règles). Il est versionné
  dans le dépôt, donc tu peux vérifier le diff avec
  `git diff docker/AdGuardHome.yaml`.
- `tor-data` conserve les guards entre les redémarrages ; si tu veux les
  renouveler : `docker compose down -v` (supprime aussi le cache d'AdGuard).
- Vérifications :

  ```bash
  docker compose ps
  docker compose logs tor --tail 20
  docker compose exec adguardhome wget -q -O- http://127.0.0.1:3000/ | head -3
  dig @127.0.0.1 github.com +short
  ```
