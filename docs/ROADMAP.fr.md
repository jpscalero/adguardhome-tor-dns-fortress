# Feuille de route

[English](ROADMAP.en.md) · [Español](ROADMAP.md) · [Français](ROADMAP.fr.md) · [Deutsch](ROADMAP.de.md) · [Português](ROADMAP.pt.md) · [Italiano](ROADMAP.it.md) · [Polski](ROADMAP.pl.md) · [Русский](ROADMAP.ru.md) · [中文](ROADMAP.zh.md) · [العربية](ROADMAP.ar.md) · [Ελληνικά](ROADMAP.el.md) · [Svenska](ROADMAP.sv.md)

> Plan par versions avec critères de sortie : [ROADMAP-3.0.0.md](ROADMAP-3.0.0.md).

Ce qui est fait se trouve dans `CHANGELOG.md`. Ici seulement ce qui **manque**, par ordre d'impact réel et avec sa raison.

## Phase 5 — Indépendance vis-à-vis des tiers

- [x] **Profil récursif avec `unbound`** : résoudre depuis la racine sans déléguer à
      Quad9/Cloudflare. Implémenté dans `config/unbound.conf.template` et
      `scripts/setup-unbound.ps1` (loopback, DNSSEC, sans journal des requêtes).
- [x] **Sélecteur de profil** (`tor` / `privacy` / `speed` / `censorship`) :
      `scripts/apply-dns-profile.ps1` réécrit le bloc des upstreams avec
      sauvegarde, validation et rollback.
- [x] **Rotation programmée des upstreams** avec vérification que le nouveau
      répond avant le changement (`scripts/rotate-upstream.ps1`, DNSSEC + rollback,
      opt-in avec `UPSTREAM_ROTATION=1`).

## Phase 6 — Observabilité sans télémétrie

- [ ] Panneau local statique (HTML + JSON) avec latence, hits, état de Tor et
      dernières alertes de la sentinelle.
- [ ] Exportateur de métriques pour Prometheus (seulement local, sans sortie).
- [x] Alertes par `ntfy`/Telegram lorsque le pipeline tombe ou que Tor change de circuit
      (`scripts/fortress-alerts.ps1`, opt-in, sans données de requêtes).

## Phase 7 — Couverture des tests

- [ ] Tests des scripts PowerShell avec Pester (failsafe, ACL, installateur
      `-DryRun`).
- [ ] Tests d'intégration sur machine virtuelle Windows avec réseau simulé.
- [ ] Vérification que `install_fortress.ps1` est idempotent (l'exécuter deux
      fois ne doit pas dupliquer les tâches ni les règles).

## Phase 8 — Portée

- [ ] Parité Linux réelle : unités `systemd` pour watchdog et failsafe, sans Docker.
- [ ] Prise en charge de Raspberry Pi / OpenWrt comme résolveur de réseau complet.
- [ ] Guide routeur : DHCP, VLAN invités et DNS par appareil.

## Idées écartées (et pourquoi)

- **Bloquer QUIC/UDP 443** : casse YouTube et une bonne partie du web moderne.
- **Double VPN sur Tor** : ajoute de la latence sans améliorer l'anonymat réel.
- **Obscurcir le trafic de la sentinelle** : inutile si le mode `aggregate` évite déjà
  d'envoyer le domaine.
