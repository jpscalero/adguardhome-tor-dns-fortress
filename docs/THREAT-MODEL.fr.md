# 🔐 Modèle de Menaces et Matrice STRIDE / LINDDUN (v3.0.0)

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Actifs Critiques Protégés

| Actif | Emplacement | Protection appliquée | Impact en cas de compromission |
| :--- | :--- | :--- | :--- |
| **Identifiants du panneau AdGuard** | `C:\AdGuardHome\config\.env` | Chiffrement Windows **DPAPI `LocalMachine`** + ACL `SYSTEM`/`Administrators` sans `Users`/AppContainer | Contrôle total du filtrage et des résolveurs amont |
| **Jeton Bearer API Fortress XDR** | `C:\FortressXDR\config\api.token` | CSPRNG 256 bits, `127.0.0.1:18443` uniquement, comparaison en temps constant (`hmac.compare_digest`) | Accès local à la télémétrie ou injection de requêtes forgées |
| **Sels HMAC (DNS Guard et XDR)** | `data/ai_salt.txt`, `C:\FortressXDR\config\hmac.salt` | Sels éphémères/locaux de 256 bits ; aucun domaine en clair n'est persisté dans le cache ou les incidents | Inversion par dictionnaire des hachages de domaines |
| **Modèles ONNX et GGUF (XDR)** | `C:\FortressXDR\models\` | Manifeste SHA-256 obligatoire en mode fail-closed (`xdr_integrity.py`) | Empoisonnement des verdicts ou exécution malveillante |
| **Topic secret `ntfy` de Snort** | `C:\Snort\etc\notify.env` | DPAPI `LocalMachine` + ACL par portées (`SYSTEM`, `Administrators`, `S-1-5-19:R`) | Réception non autorisée des métadonnées d'alertes IDS |
| **Querylog et état en direct** | RAM (`AdGuardHome`), `data/` | `querylog` 1 h en RAM, `statistics` 24 h, ACL restreinte sur `data/` et `logs/` | Profilage des habitudes de navigation |
| **Identité réseau (IP publique)** | Hors de l'hôte | Tunnel Tor à 3 sauts + `IsolateSOCKSAuth` + blocage DoT/DoQ/DoH direct | Corrélation directe d'identité par le FAI ou le résolveur |

---

## Profils d'Adversaires et Mesures d'Atténuation Réelles

| Adversaire | Capacités | Défenses actives dans v3.0.0 |
| :--- | :--- | :--- |
| **FAI avec DPI / Censure** | Inspection DNS `:53`, blocage SNI/IP, détournement NXDOMAIN | DoH sur Tor (`5336 -> 9050`), *EDNS0 Padding* 128 B, DNSSEC, GoodbyeDPI et ponts `obfs4`/`snowflake` (`tor-bridges.ps1`) |
| **Résolveur DNS tiers** | Journalisation et profilage des requêtes | Profil `tor` masquant l'IP client (rotation de circuits) ; profil `privacy` avec **Unbound récursif** sans tiers |
| **Malware local sans privilèges** | Lecture de fichiers, contournement DNS par IP littérale, DGA, beaconing, injection RWX | ACL sans `Users`/`S-1-5-21-...`, verrouillage WFP `:53`/`:853`/IP DoH, AI DNS Sentinel (18 features), Fortress XDR (4 ONNX + Sysmon + DNS Bypass + JA4 + Memscan) et Snort (76 règles) |
| **Attaquant sur le LAN** | Scan Nmap, force brute SSH/RDP/SMB, WinRM/WMI, WPAD, LLMNR/NBT-NS | LLMNR/NetBIOS/WPAD/SMBv1 désactivés, pare-feu entrant sur les ports internes et Snort IDS 76 règles avec alertes via Tor |
| **Injection de prompt via domaines/journaux** | Noms DNS, `cmdline` ou User-Agents forgés visant à manipuler le LLM 8B | Isolation stricte `<<< >>>` dans `xdr_llm_orchestrator.py`, schéma JSON imposé, consensus **Avocat du Diable** et `DRY_RUN=1` par défaut |
| **Malware avec privilèges Administrateur** | Altération de scripts, arrêt de services ou de règles | Récupération `sc failure`, Watchdog + Gardien + Analyseur, manifeste SHA-256 + Authenticode. **Non invincible** (voir [LIMITS.fr.md](LIMITS.fr.md) et Roadmap v4.0–v5.0) |

---

## Matrice STRIDE / LINDDUN Synthétique

| Catégorie | Menace concrète | Atténuation mise en œuvre | Vérification |
| :--- | :--- | :--- | :--- |
| **Spoofing (Usurpation)** | Détournement DNS/WPAD/LLMNR sur LAN ou falsification de réponse DNS | DNSSEC, `harden-network-protocols.ps1`, Snort `1000060`–`1000072` | `test_fortress.ps1` (#6, #22, #29) |
| **Tampering (Altération)** | Modification des scripts `.ps1`, des modèles ONNX/GGUF ou de `AdGuardHome.exe` | ACL sans `Users` ni SID résiduels, `integrity-check.ps1` (SHA-256 + Authenticode), `xdr_integrity.py` | `integrity-check -Verify`, `test_v45.py` |
| **Repudiation (Répudiation)** | Effacement silencieux des journaux ou arrêt des capteurs | Sysmon + Security ID `1102`, `watchdog-guard.ps1`, `analyzer-events.jsonl`, `alert.ids` avec rotation | `test_fortress.ps1` (#13, #19, #29) |
| **Information Disclosure / Linkability** | Fuite de requêtes DNS, `.onion`, secrets CLI ou IP réelle dans `ntfy` | Failsafe fail-closed, DPAPI, fichiers éphémères sans secrets CLI, `snort-notify.ps1` fail-closed via Tor, hachages HMAC salés | `guard.test.js`, `test:ai`, `gitleaks` |
| **Denial of Service (Déni de service)** | Détournement du port 53 (`SharedAccess`), chute de circuits Tor ou fuite VRAM | `IcsDnsEnabled=0`, Watchdog v3.1 gradué, temporisation bornée dans `doh-tor-bridge.js`, nettoyage des orphelins `llama-server.exe` | `guard.test.js` (#131–#140), `test_v45.py` |
| **Elevation of Privilege (Élévation)** | Écriture dans des scripts lancés par des tâches `SYSTEM` ou `LOCAL SERVICE` | `Assert-SnortScriptNotUserWritable`, purge des ACE résiduelles dans `Grant-Acl` et `Set-FortressPathAcl`, `ControlPort` avec `CookieAuthentication 1` | `npm run test:admin` (3/3), `test_fortress.ps1` (#20, #28) |

---

## Surface d'Attaque Propre au Projet

1. **Tâches planifiées sous `SYSTEM` :** exigent l'intégrité absolue du dossier d'installation ; risque atténué par des ACL protégées sans héritage, la purge des SID non privilégiés et la migration prévue vers `AllSigned` + comptes `NT SERVICE` (Issue `#29`).
2. **Ports loopback (`53`, `3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`) :** accessibles uniquement depuis `127.0.0.1` et bloqués par le pare-feu entrant ; l'API XDR (`18443`) exige un jeton Bearer 256 bits et `ControlPort` (`9051`) exige un cookie.
3. **Dépendance aux binaires externes :** `descargar-componentes.ps1` épingle les empreintes SHA-256 et vérifie Authenticode ; `fortress-xdr` vérifie le SHA-256 de chaque modèle `.onnx` et `.gguf` avant toute inférence.

---

## Hypothèses et Hors Périmètre

- **Hypothèses :** le poste n'est pas déjà compromis au niveau noyau/UEFI lors de l'installation, le compte administrateur appartient exclusivement au propriétaire et l'horloge système est fiable pour DNSSEC/TLS.
- **Hors périmètre en v3.0.0 :** anonymat vis-à-vis des sites où l'utilisateur ouvre une session personnelle, adversaire global capable de corrélation de bout en bout sur l'ensemble du réseau Tor, ou malware doté de privilèges noyau (traité partiellement dans la Roadmap v4.0 WFP et v5.0 Hyper-V Whonix ; voir [LIMITS.fr.md](LIMITS.fr.md)).
