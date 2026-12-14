# Analyseur en temps réel

[English](ANALYZER.en.md) · [Español](ANALYZER.md) · [Français](ANALYZER.fr.md) · [Deutsch](ANALYZER.de.md) · [Português](ANALYZER.pt.md) · [Italiano](ANALYZER.it.md) · [Polski](ANALYZER.pl.md) · [Русский](ANALYZER.ru.md) · [中文](ANALYZER.zh.md) · [العربية](ANALYZER.ar.md) · [Ελληνικά](ANALYZER.el.md) · [Svenska](ANALYZER.sv.md)

`fortress-analyzer.ps1` observe la forteresse DNS chaque minute et répare les
pannes connues. Il n'envoie pas d'e-mail, n'ouvre pas ses propres connexions
sortantes et ne contient aucun identifiant.

## Ce qu'il vérifie

| Zone | Vérification |
|---|---|
| Services | `AdGuardHome`, `tor` et `GoodbyeDPI` |
| DNS local | Requête réelle vers `127.0.0.1:53` en UDP et TCP |
| Tor | SOCKS `9050` et DNSPort `5350` |
| Pont 5336 | Seulement si `AdGuardHome.yaml` le déclare comme upstream |
| Système | Adaptateurs non-loopback avec `127.0.0.1`, IPv6 et règles anti-fuite |
| Fonctionnement | Heartbeat du watchdog, CPU, RAM et espace libre sur `C:` |
| Fuites | Connexions d'AdGuard vers 53/443/853 hors loopback |

## Réparations automatiques

L'analyseur n'applique que des changements limités et enregistre chacun d'eux :

- Démarre les services arrêtés.
- Remet `127.0.0.1` sur les adaptateurs qui l'ont perdu.
- Réactive les règles de pare-feu `AdGuard_Block_*`.
- Si le pont 5336 est configuré mais cassé et que `5350` répond, il change
  l'upstream en `127.0.0.1:5350` avec sauvegarde et validation `--check-config`.
- Après deux cycles avec un DNS en panne, il redémarre AdGuard avec un délai de
  cinq minutes pour éviter une boucle.
- Vide le cache DNS à la fin.

Il ne change pas `protection_enabled`, n'active pas Safe Browsing, ne touche pas
aux listes de filtres et ne désactive pas le pare-feu.

## État et exécution

```powershell
# Une passe manuelle
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once

# Analyser seulement, sans réparer
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once -NoRepair
```

La tâche `AdGuardHome_Fortress_Analyzer` s'exécute chaque minute avec le compte
actuel en S4U, fenêtre masquée, instance unique et limite de cinq minutes.
L'installateur l'enregistre et le désinstalleur la supprime.

Fichiers :

| Chemin | Contenu |
|---|---|
| `data/analyzer-state.json` | Dernier état, incidents, métriques et réparations |
| `data/analyzer-events.jsonl` | Historique des alertes et des réparations |
| `analyzer.log` | Journal avec rotation à 2 Mo |

L'état ne contient ni mots de passe ni le contenu des requêtes DNS.

## Quand il enregistre une alerte

- Premier cycle après l'installation ou après un changement d'état.
- Changement d'état (`healthy`/`degraded`).
- Changement dans la liste des incidents ou des avertissements.
- Rappel toutes les 30 minutes si l'état ne change pas.

Les alertes restent dans `data/analyzer-events.jsonl` ; elles ne sont livrées à
aucune boîte aux lettres. Un échec d'enregistrement de l'événement n'arrête ni la
réparation ni l'analyse.

## Limites

- L'analyseur ne remplace pas un SIEM, un EDR ni une surveillance externe. Si
  l'ordinateur est éteint, il n'y a pas d'analyse.
- Il peut redémarrer des services. Si vous diagnostiquez une panne, utilisez
  `-NoRepair` pour observer sans interférer.
- Les changements d'upstream sont validés avec `AdGuardHome.exe --check-config`
  et annulés si le YAML n'est pas valide.

## Retour arrière

```powershell
# Arrêter et supprimer la tâche de l'analyseur
Stop-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -Confirm:$false
```

Le désinstalleur complet supprime déjà la tâche. Ne supprimez pas
`AdGuardHome.yaml` ni les règles anti-fuite pour « revenir en arrière » :
utilisez `scripts\uninstall_fortress.ps1`.
