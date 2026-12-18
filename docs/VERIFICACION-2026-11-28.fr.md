# Vérification et correctifs de la forteresse — 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

**Version du paquet : `2.0.4`.**

## Résultat

La suite complète s'est terminée avec **23/23 tests réussis** après correction des échecs liés aux ACL, au battement de cœur (heartbeat), à NetBIOS et à la robustesse des tests DNS.

- **Avant :** 20/23.
- **Après :** 23/23.
- **DNS système :** `127.0.0.1` (AdGuard Home).
- **Internet :** fonctionnel via AdGuard/Tor ; `example.com` est résolu.
- **Services :** AdGuard Home, Tor SOCKS5 `9050`, DNS natif Tor `5350`, pont DoH `5336` et chien de garde (watchdog) actifs.
- **Manifeste :** 38 fichiers, régénéré et lisible.
- **NetBIOS/SMBv1 :** désactivés ; un redémarrage est en attente pour que la modification NetBIOS prenne pleinement effet.

> **Note importante concernant le DNS :** au début de cette passe, la carte Ethernet
> avait déjà `127.0.0.1` comme DNS. Une tentative a été faite pour la repasser en DHCP afin de
> respecter la condition de ne pas configurer le DNS manuellement, mais le mécanisme de sécurité
> (`AdGuardHome_DNS_Failsafe`) l'a réappliqué et, de plus, les règles
> `AdGuard_Block_Outbound_DNS_UDP/TCP` bloquent le port 53 pour **tout** programme.
> Avec le DHCP, le système restait sans résolution ; avec `127.0.0.1`, il fonctionne.
> `127.0.0.1` a donc été conservé pour ne pas couper Internet. Aucune nouvelle configuration n'a été laissée :
> il s'agissait de l'état préexistant maintenu par le failsafe.

## État initial

Exécution initiale :

```text
[13] Recent watchdog heartbeat ... (20654s) FAILED
[21] Script integrity and sensitive ports ... Access denied to
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... (pending: NetBIOS (1/2)) WARNING
20 of 23 tests passed
```

Des erreurs d'accès refusé apparaissaient également lors de la lecture de `edition-hardening.report.json`
et de `fortress.manifest.json` depuis le compte utilisateur.

## Causes profondes et correctifs

### 1. Heartbeat obsolète (test 13)

**Cause :** le watchdog s'exécutait en tant que `SYSTEM`. Le `permcheck` d'AdGuard Home supprime
l'entrée `SYSTEM` de l'ACL du répertoire au démarrage, si bien que le processus ne pouvait plus
écrire `watchdog.heartbeat`. De plus, la tâche `AdGuardHome_Fortress_Watchdog`
était arrêtée.

**Correctif :**

- Le watchdog et la garde (guard) ont été réenregistrés avec le compte `ARCKANGEL\jpsca` avec
  `LogonType = S4U` et `RunLevel = Highest`, et non en tant que `SYSTEM`.
- `watchdog.heartbeat` a été placé sous la propriété du groupe Administrateurs, avec accès en écriture pour
  Administrateurs et en lecture pour Utilisateurs, tout en conservant l'écriture pour SYSTEM.
- Watchdog redémarré ; heartbeat vérifié à 10 s puis à 3 s lors de la suite
  finale.

### 2. Accès refusé au manifeste et au rapport (test 21)

**Cause :** les fichiers JSON de diagnostic avaient une ACL qui n'incluait pas la lecture pour
`BUILTIN\Users` ; la suite s'exécute sans élévation de privilèges.

**Correctif :**

- `takeown /A` et `icacls` avec les SID (`*S-1-5-32-545:R`, `*S-1-5-32-544:F`,
  `*S-1-5-18:F`) sur `fortress.manifest.json`, `edition-hardening.report.json`,
  `network-hardening.state.json` et `watchdog.heartbeat`.
- Manifeste régénéré avec `integrity-check.ps1 -Create` ; 38 fichiers.
- Le manifeste et le rapport peuvent désormais être lus sans élévation.

### 3. NetBIOS en attente (test 22)

**Cause :** le durcissement n'avait pas pu s'achever car
`network-hardening.state.json` ne disposait pas d'un accès en écriture pour les Administrateurs.

**Correctif :**

- L'ACL du fichier d'état a été corrigée et
  `harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` a été exécuté avec le code de sortie 0.
- LLMNR, WPAD, NetBIOS sur TCP/IP (1 carte) et le serveur SMBv1 ont été désactivés.
- **En attente :** redémarrage pour que NetBIOS et SMBv1 deviennent pleinement effectifs ; l'état
  du registre est déjà correct.

### 4. Tests DNS fragiles (tests 4, 5, 6 et 18)

**Cause :** la suite utilisait `Resolve-DnsName -QuickTimeout` et `nslookup -port`,
qui sont peu fiables selon les versions de Windows et pouvaient produire des faux positifs ou
des blocages.

**Correctif :**

- Les vérifications utilisent `Test-FortressDnsQuery` issu de `fortress-health.ps1` : véritable requête DNS,
  délai d'expiration explicite, port explicite et RCODE.
- Le test 5 (`.onion`) et le test 6 (NXDOMAIN) utilisent la même sonde.
- Le test 18 utilise la sonde sur le port 5335/5336, sans dépendre de `nslookup`.
- Le test 17 renvoie **WARN** si le DNS est automatique : il s'agit de l'activation finale en attente,
  pas d'une défaillance de la forteresse. Avec `127.0.0.1`, il renvoie OK.
- Révision des faux positifs : les tests 1/3 rejettent les liaisons hors loopback ; le test 2
  exige la confirmation de `IsTor` avec 3 tentatives et un délai d'attente de 15 s (le premier circuit Tor
  peut prendre du temps) ; le test 14 exige un failsafe actif ; le test 16 émet un avertissement
  si le hachage est absent ; le test 19 émet un avertissement si le watchdog ou la garde sont désactivés ; le test 21
  émet un avertissement si `integrity-check.ps1` est absent.

### 5. Watchdog et garde en tant que SYSTEM

**Cause :** l'ACL d'AdGuard supprime SYSTEM ; la garde et le watchdog pouvaient se retrouver
sans permission pour écrire les journaux ou le heartbeat.

**Correctif :**

- `watchdog.ps1` et `install_fortress.ps1` enregistrent les tâches avec l'utilisateur
  courant (S4U, Highest) lorsqu'ils ne tournent pas en tant que SYSTEM.
- La garde conserve la logique d'élévation, mais ne force plus SYSTEM lors d'une installation
  normale.
- Le heartbeat est écrit au début de chaque cycle ; un échec d'écriture n'arrête pas
  le watchdog.

### 6. `repair-system.ps1` modifiait le DNS sans avertissement

**Cause :** le script fixait `127.0.0.1` sur chaque carte IPv4 à chaque exécution.
C'est pourquoi Ethernet restait en configuration manuelle après un retour en DHCP.

**Correctif :**

- Nouveau paramètre `-SetSystemDns`. Sans lui, le script **ne touche pas au DNS** et
  laisse un message dans le journal.
- L'activation finale doit être explicite :
  `powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- L'installateur fixe toujours `127.0.0.1` dans le cadre de l'installation ; c'est le
  comportement attendu de la forteresse.

### 7. Le DNS automatique n'est pas viable avec les règles anti-fuite

**Preuve :** après `Set-DnsClientServerAddress -ResetServerAddresses`, l'interface
a été laissée sur `192.168.0.1` avec le DHCP actif, mais :

- `Resolve-DnsName example.com` a expiré (timeout).
- `Resolve-DnsName example.com -Server 192.168.0.1` a également expiré.
- `Resolve-DnsName example.com -Server 9.9.9.9` a également expiré.
- `Resolve-DnsName example.com -Server 127.0.0.1` a renvoyé `104.20.23.154`.
- Le journal du failsafe indiquait à 17:40 :
  `Ethernet: foreign DNS 192.168.0.1; AdGuard answers, adopting 127.0.0.1`.

Les règles `AdGuard_Block_Outbound_DNS_UDP` et `AdGuard_Block_Outbound_DNS_TCP`
ont `Program = Any`, `RemoteAddress = Any` et `RemotePort = 53` ; elles bloquent tout
trafic DNS sauf le loopback sur lequel écoute AdGuard. C'est pourquoi l'état fonctionnel
est `127.0.0.1`. Le failsafe `AdGuardHome_DNS_Failsafe` (différent de
`AdGuardHome_Fortress_Failsafe`, qui est désactivé) le réapplique toutes les quelques
minutes.

**Décision :** ne pas désactiver ce failsafe ni ouvrir le port 53 sans un audit de
confidentialité ; cela laisserait le système sans résolution ou permettrait des fuites.

### 8. Test DHCP contrôlé (17:48)

`test-dhcp-mode.ps1` a été exécuté avec restauration automatique dans `finally` :

- `AdGuardHome_DNS_Failsafe`, la garde et le watchdog ont été mis en pause.
- `AdGuard_Block_Outbound_DNS_UDP/TCP` ont été temporairement désactivées.
- Ethernet a été laissé en DHCP avec le DNS `192.168.0.1`.
- Le port TCP 53 du routeur a répondu `True`, mais les requêtes DNS ont été **refusées**
  (`REFUSED`).
- Le système et HTTPS ont échoué ; le script a restauré immédiatement les règles, les tâches et
  `127.0.0.1`.
- L'utilisateur a explicitement approuvé l'état final `127.0.0.1`.

Conclusion : le routeur ne propose pas de DNS utilisable ; le DHCP ne peut pas résoudre sur ce
réseau sans changer de routeur ou autoriser un DNS public direct. L'état
`127.0.0.1` est celui qui est approuvé et le seul fonctionnel.

## Modifications du dépôt

| Fichier | Modification |
|---|---|
| `scripts/test_fortress.ps1` | Véritable sonde DNS dans les tests 4/5/6/18 ; tests 1/2/3/14/16/19/21 sans faux positifs ; WARN honnête dans le test 17 |
| `scripts/watchdog.ps1` | Garde avec l'utilisateur S4U lorsqu'il ne s'agit pas de SYSTEM ; heartbeat existant vérifié |
| `scripts/install_fortress.ps1` | Copie `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` et `set-adguard-upstreams.js` ; watchdog avec l'utilisateur S4U |
| `scripts/repair-system.ps1` | Consolidé : ACL, règles entrantes 3000/9050, tâches S4U, durcissement, attente DNS et manifeste. `-SetSystemDns` fixe `127.0.0.1` ; sans ce drapeau, il ne touche pas au DNS |
| `scripts/test-dhcp-mode.ps1` | Diagnostic DHCP avec restauration automatique ; ne fait pas partie de l'exécution normale |
| `docs/VERIFICACION-2026-11-28.md` | Ce document |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | Références et diagnostics |

Copies déployées dans `C:\AdGuardHome` : `test_fortress.ps1`, `fortress-health.ps1`,
`watchdog.ps1` et `repair-system.ps1`. Les correctifs ponctuels ont été supprimés ; le diagnostic
DHCP réside uniquement dans le dépôt et n'est pas copié vers l'environnement d'exécution.

## Preuve finale

```text
[1] Port 53 UDP ... OK
[2] Tor SOCKS5 tunnel ... (Exit IP confirmed) OK
[3] Tor native DNS ... OK
[4] Local DNS resolution ... (1892ms) OK
[5] .onion domains ... OK
[6] Telemetry blocking ... OK
[7] GoodbyeDPI ... OK
[8] AI Sentinel ... OK
[9] Decoy DNS ... OK
[10] Port 53 / ICS ... OK
[11] config\.env restricted ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe active ... (active: AdGuardHome_DNS_Failsafe) OK
[15] Browser DoH ... OK
[16] Binary integrity ... OK
[17] Real Windows DNS ... (Ethernet) OK
[18] Active DNS profile ... (DoH/Tor bridge 127.0.0.1:5336) OK
[19] Watchdog and guard ... OK
[20] Protected directory and recovery ... OK
[21] Script integrity and ports ... OK
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... OK
[23] DoH/Tor bridge ... (bridge PID 15556) OK

ALL TESTS PASSED (23/23): FORTRESS 100% ACTIVE
```

La suite renvoie désormais **exit 0 uniquement si `$passed -eq $total`**. Tout `FAILED` ou
`WARN` produit **exit 1**, de sorte qu'une intégration continue (CI) ou un script ne peut pas interpréter une
suite incomplète comme un succès. `repair-system.ps1` se termine également avec **exit 1** si AdGuard ne
résout pas après la réparation.

Commande reproduite :

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Sortie enregistrée dans [test-final-20261128.txt](test-final-20261128.txt) et dans
`C:\AdGuardHome\data\test-final-20261128.txt`.

## Limites et prochaines étapes

1. **Redémarrer Windows** pour finaliser NetBIOS/SMBv1. La suite lit déjà le
   bon état, mais la carte réseau peut conserver NetBIOS jusqu'au redémarrage.
2. **Ne pas exécuter** `test-dhcp-mode.ps1` pendant les heures de travail : il désactive
   temporairement les règles anti-fuite pour mesurer le DHCP. Il se restaure automatiquement, mais ce n'est pas un
   script de production. Le DNS final est défini délibérément avec
   `repair-system.ps1 -SetSystemDns`.
3. **Ne pas désactiver `AdGuardHome_DNS_Failsafe`** sans plan alternatif : c'est
   lui qui maintient le DNS sur `127.0.0.1` tant qu'AdGuard répond.
4. **Journal AdGuard :** `C:\AdGuardHome\AdGuardHome.log` conserve d'anciennes entrées et le
   service actuel n'y écrit plus ; cela n'affecte pas la suite. Si vous avez
   besoin de diagnostics de service, examinez la configuration `log.file`.
5. **GitHub :** publié sur la branche `main` de
   `github.com/jpscalero/adguardhome-tor-dns-fortress` avec le commit de version 2.0.4.
   Aucun tag ni aucune release n'ont été créés automatiquement.

## Dépôt et publication

- Dépôt distant : `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
  (`origin`, branche `main`).
- État : publié sur `main` avec le commit de version 2.0.4 ; il inclut les
  modifications précédentes de la forteresse qui étaient en attente dans l'arborescence.
- Aucun tag ni aucune release n'ont été créés automatiquement. La release GitHub est générée par
  le workflow `release.yml` lorsqu'il est déclenché sur un tag existant.

## Comment revenir en arrière

```powershell
# Revert the network hardening
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Back to DHCP (only if you accept that automatic DNS may not resolve)
# DHCP diagnostic (self-restores 127.0.0.1; do not use in production)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restore the fortress state from the manifest
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Avant de revenir en arrière, exportez une copie de `AdGuardHome.yaml` et de `config\.env` ; le
manifeste ne remplace pas une sauvegarde des données.

---

## Mise à jour v2.2.9

Cette traduction est basée sur la version 2.2.3 conservée dans la sauvegarde locale. Les nouveautés 2.2.4–2.2.9 (installateur vérifié SHA-256/Authenticode, notifications Snort fail-closed via Tor, failsafe DNS tolérant, 55 règles Snort et 12 langues) sont détaillées dans [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
