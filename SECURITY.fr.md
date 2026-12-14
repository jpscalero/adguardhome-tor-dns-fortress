# Politique de sécurité

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Versions prises en charge

| Version | Prise en charge |
| ------- | ------------------ |
| 2.x     | :white_check_mark: |
| 1.0.x   | Corrections critiques uniquement |
| < 1.0   | :x:                |

## Signaler une vulnérabilité

Le projet AdGuard Home DNS Fortress prend très au sérieux la sécurité de son pipeline de confidentialité et d'anti-censure.

Si vous découvrez une vulnérabilité de sécurité, une fuite DNS, un mécanisme de contournement ou un problème d'exposition d'identifiants :

1. **N'ouvrez PAS** d'issue publique sur GitHub.
2. Signalez la vulnérabilité en privé via [GitHub Security Advisories](https://github.com/jpscalero/adguardhome-tor-dns-fortress/security/advisories/new) ou en contactant le mainteneur du dépôt.
3. Fournissez des étapes de reproduction détaillées, y compris la version de PowerShell/Node.js, la build de Windows et les extraits de journaux pertinents (identifiants et IP masqués).

### Principes d'architecture de sécurité

- **Aucune fuite DNS non chiffrée** : tout le trafic sortant des upstreams doit passer par Tor SOCKS5 ou par des protocoles chiffrés (DoH, DoT, DoQ).
- **Intégration Windows non destructive** : nous ne désactivons pas les services essentiels de Windows et nous ne modifions pas les mappages de DLL système protégées.
- **Zéro secret dans le dépôt** : aucun identifiant, clé privée ou jeton personnel n'est commité dans le contrôle de version.

## Périmètre

Les éléments suivants sont considérés comme des vulnérabilités de ce projet :

- exécution de code non désirée via les scripts ou les lanceurs ;
- exposition d'identifiants (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, sel de hachage) ;
- fuites DNS que la documentation prétend empêcher ;
- élévation de privilèges depuis les tâches planifiées ou les services ;
- déni de service local provoqué par le watchdog ou le failsafe.

**Hors périmètre** : les vulnérabilités d'AdGuard Home, de Tor ou de GoodbyeDPI (signalez-les à leurs projets), et les décisions de configuration documentées dans `docs/LIMITS.md`.

## Versions prises en charge

| Version | Prise en charge |
| --- | --- |
| 2.x | Oui |
| 1.0.x | Corrections critiques uniquement |

## Engagements

- Accusé de réception sous 72 heures.
- Aucune issue publique n'est ouverte tant qu'un correctif ou une atténuation n'existe pas.
- Le rapporteur est crédité sauf s'il demande le contraire.
- Ce projet est maintenu à but non lucratif et sans garantie (voir `LICENSE`).
