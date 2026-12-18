# Surveillance et correction de la forteresse - 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

Version du paquet **: `2.0.4`.**

## Résultat

La suite complète terminée aux tests **23 / 23 avancés** après correction
Échec des tests ACL, Heartbeat, NetBIOS et DNS robustes.

- **Avant:** 20 / 23.
- **après:** 23 / 23.
- Système DNS **:** `127.0.0.1` (AdGuard Home).
- **Internet: L'exploitation de** par AdGuard / Tor `example.com` résout.
- Services **:** AdGuard Home, Tor SOCKS5 `9050`, DNS natif de Tor `5350`,
DoH Pont `5336` et chien de garde actif.
- Manifeste **:** 38 fichiers, régénérés et lisibles.
- **NetBIOS / SMBv1:** désactivé une remise à zéro reste en suspens pour
NetBIOS reste pleinement efficace.

> **Note DNS importante:** au début de ce tour l'adaptateur
> Ethernet avait déjà `127.0.0.1` comme DNS. Il essayait de retourner à DHCP
> respecter la condition de ne pas régler manuellement le DNS mais Failescure
> (`AdGuardHome_DNS_Failsafe`) réappliquée et, en outre, des règles
> `AdGuard_Block_Outbound_DNS_UDP/TCP` block port 53 pour **tout**
> programme. avec DHCP, le système est resté sans résolution. avec `127.0.0.1`
> fonctionne. `127.0.0.1` a été préservé pour éviter de briser Internet. Il n'a pas laissé de
> nouvelle configuration: C'était l'état préexistant que Failsecure conserve.

## Ligne de base

Mise en œuvre initiale:

```text
[13] Heartbeat del watchdog reciente ... (20654s) FAILED
[21] Integridad de scripts y puertos sensibles ... Acceso denegado a
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... (pendiente: NetBIOS (1/2)) AVISO
20 de 23 pruebas superadas
```

L'accès a également été refusé car ils lisent `edition-hardening.report.json` et
`fortress.manifest.json` à partir du compte utilisateur.

## causes profondes et corrections

### 1. Vieille battement du cœur (Test 13)

**Cause: Le chien de garde de** a été lancé comme `SYSTEM`. `permcheck` de AdGuard
Accueil supprime l'entrée de `SYSTEM` dans le répertoire ACL après le démarrage, donc
Que le processus a cessé d'écrire `watchdog.heartbeat`. En outre, la tâche
`AdGuardHome_Fortress_Watchdog` a eu lieu.

**Rectificatif:**

- Gardien et chien de garde réenregistré avec compte `ARCKANGEL\jpsca` avec
`LogonType = S4U` et `RunLevel = Highest`, pas comme `SYSTEM`.
- `watchdog.heartbeat` est devenu la propriété du groupe Administrateurs et
attribué écrire aux administrateurs et lire aux utilisateurs tout en maintenant
écrire pour le système.
- Réinitialisé Heartbeat Heartdog vérifié à 10 s puis 3 s dans la suite finale.

### 2. Refus d'accès au manifeste et à la déclaration (test 21)

**Cause:** Le diagnostic JSON avait un ACL qui n'incluait pas la lecture pour
`BUILTIN\Usuarios` La suite fonctionne sans élévation.

**Rectificatif:**

- `takeown /A` et `icacls` avec Sids (`*S-1-5-32-545:R`,
`*S-1-5-32-544:F`, `*S-1-5-18:F`) et `fortress.manifest.json`,
`edition-hardening.report.json`, `network-hardening.state.json` et
`watchdog.heartbeat`.
- Reculté avec `integrity-check.ps1 -Create` 38 fichiers.
- Le manifeste et le rapport peuvent être lus sans élévation.

### 3. NetBIOS en suspens (essai 22)

**Cause:** le durcissement n'avait pas pu être complété parce que
`network-hardening.state.json` n'avait pas écrit pour les administrateurs.

**Rectificatif:**

- L'état ACL a été corrigé et exécuté
`harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` avec sortie 0.
- Adapté LLMNR, WPAD, NetBIOS sur le serveur TCP / IP (1 adaptateur) et SMBv1.
- Boucles d'oreilles **:** Reboot pour avoir NetBIOS et SMBv1 complètement
Personnel militaire Le statut de l'inscription a déjà raison.

### 4. Essais DNS fragiles (essais 4, 5, 6 et 18)

**Cause:** La suite utilisée `Resolve-DnsName -QuickTimeout` et
`nslookup -port`, ils sont peu fiables dans toutes les versions de Windows et pourraient
donner faux positif ou blocage.

**Rectificatif:**

- Les contrôles utilisent `Test-FortressDnsQuery` `fortress-health.ps1`:
consultation DNS réelle, délai explicite, port explicite et RCODE.
- L'essai 5 (`.onion`) et l'essai 6 (NXDOMAIN) utilisent la même sonde.
- Test 18 utilise la sonde contre le port 5335 / 5336, sans compter sur `nslookup`.
- Test 17 retourne **WARN** si les DNS sont automatiques: C'est l'activation.
final exceptionnel, pas un échec de la forteresse. avec `127.0.0.1` retourne OK.
- Examen des faux positifs: Essai 1 / 3 fixations rejetées en dehors du retour en boucle
L'essai 2 exige de confirmer `IsTor` avec 3 rétractations et un délai de 15 s (première
Le circuit de tor peut prendre un certain temps) L'essai 14 nécessite un essai actif de sécurité 16
prévenir si le Hash manque Test 19 avertit si le chien de garde / tuteur sont
désactivé Le test 21 indique si `integrity-check.ps1` reste.

### 5. Gardien et chien de garde en tant que système

**Cause:** AdGuard ACL supprime le système Le gardien et le chien de garde pourraient
manque de permission pour écrire login / Heartbeat.

**Rectificatif:**

- `watchdog.ps1` et `install_fortress.ps1` enregistrent les tâches avec les utilisateurs
actuellement (S4U, le plus élevé) quand ils ne sont pas exécutés comme SYSTEM.
- Le Gardien préserve la logique de l'élévation, mais ne force plus SYSTEME dans une
installation régulière.
- Le rythme cardiaque est écrit au début de chaque cycle Pas d'échec d'écriture
Arrêtez le chien de garde.

### 6. `repair-system.ps1` changeait de DNS sans avertissement

**Cause: script** attaché `127.0.0.1` à tous les adaptateurs IPv4 à chaque fois
C'était couru. C'est pourquoi Ethernet est resté manuel après
Une restauration au DHCP.

**Rectificatif:**

- Nouveau paramètre `-SetSystemDns`. Sans cela, le script **ne joue pas le DNS** et quitte
Un message au journal.
- L'activation finale devrait être explicite:
`powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- L'installateur continue de régler `127.0.0.1` dans le cadre de l'installation. C'est à lui
La conduite attendue de la forteresse.

### 7. Le DNS automatique n'est pas réalisable avec les règles anti-évasion

**Preuve:** après `Set-DnsClientServerAddress -ResetServerAddresses`,
l'interface est restée à `192.168.0.1` et DHCP activé mais:

- `Resolve-DnsName example.com` a passé son temps d'attente.
- `Resolve-DnsName example.com -Server 192.168.0.1` a également passé son temps.
- `Resolve-DnsName example.com -Server 9.9.9.9` a également passé son temps.
- `Resolve-DnsName example.com -Server 127.0.0.1` est retourné
  `104.20.23.154`.
- Le registre de Failsafe est indiqué à la page 17: 40:
`Ethernet: DNS 192.168.0.1 ajeno; AdGuard responde, adoptando 127.0.0.1`.

Les `AdGuard_Block_Outbound_DNS_UDP` et
`AdGuard_Block_Outbound_DNS_TCP` ont `Program = Any`, `RemoteAddress = Any`
et `RemotePort = 53` Ils bloquent tous les DNS mais le loopback auquel AdGuard assiste.
C'est pourquoi le statut fonctionnel est `127.0.0.1`. L'échec
`AdGuardHome_DNS_Failsafe` (autres que `AdGuardHome_Fortress_Failsafe`,
) Réappliquer toutes les quelques minutes.

**Décision:** ne désactive pas le port 53 Failsafe ou ouvert sans examen
La protection de la vie privée laisserait le système sans résolution ni fuite.

### 8. Essai de contrôle DHCP (17: 48)

`test-dhcp-mode.ps1` a été exécuté avec restauration automatique à `finally`:

- `AdGuardHome_DNS_Failsafe`, le Gardien et le Gardien ont été interrompus.
- `AdGuard_Block_Outbound_DNS_UDP/TCP` a été temporairement désactivé.
- Ethernet est resté à DHCP avec DNS `192.168.0.1`.
- Le TCP 53 de Roulter a répondu `True` mais les consultations du DNS ont été
**a rejeté** (`REFUSED`).
- Le système et HTTPS ont échoué. le script a restauré les règles, les tâches et
`127.0.0.1` immédiatement.
- L'utilisateur a explicitement approuvé le statut final `127.0.0.1`.

Conclusion: le routeur n'offre pas de DNS utilisable; DHCP ne peut pas résoudre à
ce réseau sans changer le routeur ou autoriser le DNS public direct. L'État
`127.0.0.1` est approuvé et seulement fonctionnel.

## Changements au répertoire

| Ficéron | Changement |
|---|---|
| `scripts/test_fortress.ps1` | DNS réel en 4 / 5 / 6 / 18 tests Essai 1 / 2 / 3 / 14 / 16 / 19 / 21 sans faux positif WRNA honnête à l'essai 17 |
| `scripts/watchdog.ps1` | Guardian avec utilisateur S4U quand ce n'est pas SYSTEM vérifié Heartbeat existant |
| `scripts/install_fortress.ps1` | Copia `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` et `set-adguard-upstreams.js` montre avec l'utilisateur S4U |
| `scripts/repair-system.ps1` | Regroupement: ACL, règles entrantes 3000 / 9050, tâches S4U, durcissement, DNS et collecteur. `-SetSystemDns` fixe `127.0.0.1` Sans le drapeau ne touche pas le DNS |
| `scripts/test-dhcp-mode.ps1` | Le diagnostic DHCP avec restauration automatique n'est pas une opération régulière |
| `docs/VERIFICACION-2026-11-28.md` | Ce document |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | Références et diagnostic |

Copies déployées à `C:\AdGuardHome`: `test_fortress.ps1`,
`fortress-health.ps1`, `watchdog.ps1` et `repair-system.ps1`. Les patchs d'un
seule l'utilisation a été éliminée; Le diagnostic DHCP ne vit que dans le dépôt et ne vit pas
Des copies pour la course.

## Preuves finales

```text
[1] Puerto 53 UDP ... OK
[2] Túnel Tor SOCKS5 ... (Exit IP confirmada) OK
[3] DNS nativo de Tor ... OK
[4] Resolución DNS local ... (1892ms) OK
[5] Dominios .onion ... OK
[6] Bloqueo de telemetría ... OK
[7] GoodbyeDPI ... OK
[8] Centinela AI ... OK
[9] Decoy DNS ... OK
[10] Puerto 53 / ICS ... OK
[11] config\.env restringido ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe activo ... (activa: AdGuardHome_DNS_Failsafe) OK
[15] DoH del navegador ... OK
[16] Integridad del binario ... OK
[17] DNS real de Windows ... (Ethernet) OK
[18] Perfil DNS activo ... (puente DoH/Tor 127.0.0.1:5336) OK
[19] Watchdog y guardián ... OK
[20] Directorio protegido y recuperación ... OK
[21] Integridad de scripts y puertos ... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... OK
[23] Puente DoH/Tor ... (puente PID 15556) OK

TODAS LAS PRUEBAS SUPERADAS (23/23): FORTALEZA 100% ACTIVA
```

La Suite retourne maintenant l'examen **0 seulement si `$passed -eq $total`**. Toutes
`FAILED` ou `WARN` production **EXIT 1** afin que CI ou un script ne puisse pas
jouer comme succès une suite incomplète. `repair-system.ps1` sort également
avec **EXIT 1** si AdGuard ne résout pas après réparation.

Commande reproduite:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Départ enregistré à [test-final-20261128.txt](test-final-20261128.txt) et à
`C:\AdGuardHome\data\test-final-20261128.txt`.

## Limites et étapes suivantes

1. **Reboot Windows** pour compléter NetBIOS / SMBv1. La suite lit déjà
bon statut, mais l'adaptateur peut préserver NetBIOS jusqu'à redémarrer.
2. **Ne pas exécuter** `test-dhcp-mode.ps1` en utilisant: désactivé
Règles anti-évasion temporaires pour mesurer le DHCP. C'est automatique.
Mais ce n'est pas un script de production. Le DNS final sera délibérément réglé
avec `repair-system.ps1 -SetSystemDns`.
3. **Ne pas désactiver `AdGuardHome_DNS_Failsafe`** sans autre plan: C'est à lui
Cela maintient le DNS à `127.0.0.1` comme AdGuard répond.
4. **Log par AdGuard:** `C:\AdGuardHome\AdGuardHome.log` conserve les entrées
old and currently service n'y écrit pas Cela n'affecte pas la suite. Si
besoin de diagnostic de service, examiner la configuration `log.file`.
5. **GitHub:** publié dans la branche `main` de
`github.com/jpscalero/adguardhome-tor-dns-fortress` avec
2.0.4. Aucune balise n'a été créée ou publiée automatiquement.

## Dépôt et publication

- Retraite `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
(`origin`, branche `main`).
- État: publié dans `main` avec l'engagement de la version 2.0.4. comprend
des changements antérieurs à la forteresse qui étaient en attente à l'arbre.
- Aucune balise n'a été créée ou publiée automatiquement. La sortie de GitHub est générée avec
le workflow `release.yml` lorsqu'il est expédié sur une balise existante.

## Comment inverser

```powershell
# Revertir el hardening de red
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Volver a DHCP (solo si se acepta que el DNS automático puede no resolver)
# Diagnóstico DHCP (auto-restaura 127.0.0.1; no usar en producción)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restaurar el estado de la fortaleza desde el manifiesto
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Avant de revenir, exporter une copie de `AdGuardHome.yaml` et `config\.env`.
Le manifeste ne remplace pas une sauvegarde des données.
