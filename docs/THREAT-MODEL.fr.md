# Modèle de menaces

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Actifs à protéger

| Actif | Où il vit | Impact en cas de fuite |
|---|---|---|
| Mot de passe du panneau AdGuard | `config/.env` | Contrôle total du DNS du réseau |
| Clé de l'API Gemini | `config/.env` | Dépenses et requêtes en votre nom |
| Sel des hachages de domaine | `data/ai_salt.txt` | Réversion par dictionnaire des hachages envoyés |
| Historique des requêtes | `data/`, `logs/` | Profil de navigation complet |
| IP publique | Hors de l'équipement | Corrélation d'identité |

## Adversaires

| Adversaire | Capacité | Ce que fait la forteresse |
|---|---|---|
| FAI avec DPI | Voit les métadonnées, peut bloquer par SNI/DNS | DoH sur Tor + GoodbyeDPI |
| Résolveur tiers | Voit les requêtes s'il est utilisé en clair | Profil `tor` : Quad9 DoH via le pont local et SOCKS5 (sans connexion directe) ; profil `privacy` : Unbound récursif local |
| Logiciel malveillant local sans privilèges | Lit les fichiers de l'utilisateur, lance des processus | ACL du `.env`, règles de pare-feu, sentinelle |
| Logiciel malveillant local avec administrateur | Tout | ACL, récupération des services, watchdog avec répétition, gardien, intégrité SHA256 et pare-feu entrant. **Pas invincible** : voir `LIMITS.md` |
| Site web visité | Voit la session, les cookies, l'empreinte | Empreinte uniforme (RFP), cookies isolés et WebRTC désactivé ; une session ouverte identifie encore |
| Application empaquetée du système | Lit les fichiers avec ACL héritée | Le SID `S-1-15-3-...` est retiré du `.env` |
| Reconnaissance ou fuites sur le LAN | Analyse Nmap, SSH/RDP, WPAD, mDNS/LLMNR ou fuite `:53`/`:853` | Durcissement LLMNR/NBT-NS/WPAD + détection passive Snort IDS (`config/local.rules`) avec alerte limitée via Tor |
| Observateur réseau du bâtiment | Motifs de trafic | Padding de Tor ; latence non masquable |

## Surface d'attaque du projet lui-même

1. **Tâches planifiées avec SYSTEM** : elles exécutent PowerShell depuis un chemin fixe. Si
   un utilisateur sans privilèges peut écrire dans `C:\AdGuardHome`, il peut escalader.
   Mitigation : installer dans un chemin avec ACL administrateurs.
2. **Lanceurs `.vbs`/`.cmd`** : ils résolvent des chemins relatifs ; un `.cmd` déposé
   à côté du lanceur serait exécuté. Mitigation : priorité aux chemins absolus et
   vérification de l'existence avant exécution.
3. **API locale d'AdGuard Home** : écoute sur `127.0.0.1` avec Basic Auth. Tout
   processus local qui lit le `.env` contrôle le DNS. Mitigation : ACL restreinte.
4. **Sentinelle** : c'est le seul composant qui parle à Internet hors de Tor.
   Mitigation : `AI_MODE=aggregate` par défaut, `off` pour zéro sortie et `local`
   pour Ollama.
5. **`icacls /restore`** : si la sauvegarde d'ACL est manipulée, l'accès peut être élargi.
   Mitigation : la sauvegarde vit dans `C:\AdGuardHome\config` avec la même
   protection de dossier.

## Hypothèses

- L'équipement n'est pas compromis avec des privilèges d'administrateur.
- L'utilisateur installe depuis un compte administrateur et ne partage pas ce compte.
- Les binaires d'AdGuard Home et de Tor proviennent de leurs sources officielles.
- L'horloge du système est correcte (DNSSEC et TLS en dépendent).

## Hors périmètre

- L'anonymat face au site visité.
- La protection contre un adversaire global qui corrèle le trafic aux extrémités du
  réseau Tor (attaque de bout en bout).
- La censure qui bloque simultanément Tor, DoH et GoodbyeDPI : dans ce scénario, il faut
  utiliser des bridges (`config/torrc.template`).
