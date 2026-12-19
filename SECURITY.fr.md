# Politique de sécurité

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Versions prises en charge

| Version | Support |
|---|---|
| 2.2.x | Oui (`Latest`) |
| 2.0.x - 2.1.x | Correctifs critiques uniquement |
| 1.x | Non |

## Comment signaler une vulnérabilité

N'ouvrez pas de ticket public avec des détails exploitables. Utilisez l'avis privé (`Security > Report a vulnerability`) et indiquez les étapes de reproduction, l'impact et la version concernée. Nous répondons sous 72 heures ouvrées environ.

Si vous trouvez une fuite DNS, un contournement d'ACL ou une exécution de code, ne le publiez pas avant qu'un correctif existe. Appliquez ces mesures immédiates :

1. Désactivez la redirection de ports du routeur vers cet ordinateur.
2. Vérifiez que `config/.env` n'est lisible que par les administrateurs et SYSTEM.
3. Exécutez `COMPROBAR.cmd` et conservez `logs/` avant de modifier la configuration.

## Principes de conception

- **Fail-closed par défaut** : si Tor est indisponible, le profil `tor` n'utilise pas de DNS public ; `fallback_dns: []` et la résolution sort par `127.0.0.1:9050` (SOCKS5) via le pont DoH local. Si `privacy` est activé, Unbound résout récursivement avec `qname-minimisation`.
- **Privilège minimal** : les services s'exécutent avec des comptes dédiés, les tâches SYSTEM ne lancent que des scripts avec ACL administrateur et le panneau écoute sur `127.0.0.1`.
- **Secrets hors de Git** : `config/.env` stocke les identifiants et les clés ; il n'est jamais versionné. Renouvelez `TOR_CONTROL_PASSWORD`, `ADGUARD_PASSWORD` et `GEMINI_API_KEY` en cas de suspicion d'exposition.

## Portée et limites

Ce projet réduit la surveillance passive et le détournement DNS, mais il n'est pas un anonymat absolu. Hors périmètre :

- Un attaquant disposant des droits administrateur local ou d'un accès physique à l'ordinateur.
- Des identifiants divulgués par l'utilisateur (par exemple en collant `ADGUARD_PASSWORD`, `GEMINI_API_KEY` ou `TOR_CONTROL_PASSWORD` dans une conversation).
- Les sites qui relient votre session connectée à votre identité.
- Les applications empaquetées qui conservent des accès hérités sur `data/` ou `logs/`.
- Les failles du firmware du routeur, les VPN tiers ou les navigateurs sans isolation.

Les limites détaillées et le modèle de menaces se trouvent dans `docs/LIMITS.fr.md` et `docs/THREAT-MODEL.fr.md`.

## Engagement de divulgation coordonnée

- Nous accusons réception du signalement sous 3 jours ouvrés au maximum.
- Nous préparons un correctif et un test de régression avant de publier les détails.
- Nous créditons le chercheur sur demande, sauf s'il préfère l'anonymat.
- Nous publions l'avis et le correctif sous la licence du projet (`LICENSE`).
