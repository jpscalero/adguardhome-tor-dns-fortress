# 🗺️ Feuille de Route Directrice et Recherche Approfondie : Forteresse DNS + XDR (`v3.0.0 → v5.0.0`)

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Principe directeur :** aucune version n'avance par effet d'annonce ni promesse creuse. Chaque jalon n'est livré que lorsque ses critères de sortie disposent d'une vérification automatisée en CI, de tests de non-régression et d'une validation réelle en direct (`scripts/test_fortress.ps1`), sans jamais promettre de fausses garanties au-delà de [docs/LIMITS.fr.md](LIMITS.fr.md).

## État Actuel Livré (`v3.0.0` sur l'évolution `2.2.10 → 2.3.0 → 3.0.0`)

Sur le socle durci hérité de `2.2.10` et `2.3.0`, la version **`v3.0.0`** consolide une architecture unifiée en 6 couches déjà opérationnelle et vérifiée en production :

- **Noyau DNS, Tor, Unbound et Anti-Fuites :** AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 h en RAM, PSL réelle), pont `doh-tor-bridge.js` (*EDNS0 Padding* 128 B RFC 8467, `IsolateSOCKSAuth`, rotation réactive), **Unbound récursif** (`privacy`, anti-rebinding), failsafe *fail-closed* par défaut, Watchdog v3.1 gradué, `ControlPort` avec `CookieAuthentication 1`, DPAPI sur `.env` et purge automatique des ACE résiduelles (`S-1-5-21-...`).
- **AI DNS Sentinel + Fortress XDR Local v4.5.2 :** 18 signaux DNS locaux (`ai_dns_features.js`, baseline, allowlist), API loopback `127.0.0.1:18443` avec Bearer 256 bits, **4 modèles ONNX**, **400 règles Sigma**, **YARA paresseux**, **Sysmon natif `wevtapi.dll`**, **JA4 en streaming (`tshark`)**, **DNS Bypass (Sysmon 3 vs 22 + cache `Dnscache`)**, **Memscan RWX HVCI**, **Graphe Temporel anti-FP** et **LLM 8B à la demande** (`Foundation-Sec-8B` + **Avocat du Diable**, nettoyage d'orphelins et **0 MiB de VRAM au repos**).
- **Snort 2.9.20 Win64 IDS étendu à 76 règles :** détection passive Npcap coexistant avec WinDivert couvrant les fuites DNS/DoT/DoQ/DoH, le tunneling DNS, les fuites `.onion`, les C2 modernes (Cobalt Strike/Sliver/IRC), le mouvement latéral (WinRM/WMI/SMB/Kerberos/LDAP), les LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`), les alertes `ntfy` DPAPI via Tor en mode fail-closed et l'alimentation directe du XDR.
- **Qualité et Chaîne Logistique :** **174 tests automatisés** (`140` guard + `11` IA + `3` admin + `20` XDR pytest), CI 7/7 sous Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, `gitleaks` sur l'historique complet, documentation en 12 langues et SLSA Provenance sur les Releases.

---

## Architecture Évolutive (`v3.0.0 → v5.0.0`)

```mermaid
flowchart LR
    V30["v3.0.0 Actuelle<br/>DNS+Tor+Unbound<br/>XDR v4.5.2 + Snort 76"] --> V31["v3.1.0<br/>GNN ONNX + 4 QLoRA<br/>Snort-XDR + SMHNR + Panneau"]
    V31 --> V35["v3.5.0<br/>Sharding Multi-DoH<br/>ODoH + SPKI + PQ + ECH"]
    V35 --> V40["v4.0.0<br/>WFP Killswitch + Snort 3<br/>Suricata JA4 + Anti-Forensique"]
    V40 --> V45["v4.5.0<br/>AllSigned + HMAC-DPAPI<br/>SBOM + Fuzzing + Linux/VLAN"]
    V45 --> V50["v5.0.0<br/>Arti Rust + Vanguards<br/>Hyper-V Whonix + SOC Local"]
```

---

## Carte des Milestones et des 28 Issues RFC sur GitHub

Tous les axes de recherche approfondie sont consignés sous forme de **28 Issues RFC (`#6`–`#33`)** regroupées en **5 Milestones** et synchronisables avec GitHub Projects v2 via `tools/sync-github-project.ps1` :

| Milestone | Orientation principale | Issues RFC incluses |
| :--- | :--- | :--- |
| **`v3.1.0`** | IA/XDR Nouvelle Génération, Pipeline Snort↔XDR, SMHNR et Observabilité Loopback | `#6`–`#9`, `#16`–`#17`, `#20`, `#23`–`#24`, `#32` |
| **`v3.5.0`** | Anonymat DNS Distribué, ODoH RFC 9230, Post-Quantique et ECH | `#12`–`#15`, `#18`–`#19` |
| **`v4.0.0`** | Killswitch WFP dans le Noyau, Snort 3 / Suricata 7–8 JA4 et Anti-Forensique | `#21`–`#22`, `#25`, `#27` |
| **`v4.5.0`** | Moindre Privilège (`AllSigned` / `NT SERVICE`), Chaîne Logistique SLSA/SBOM et Linux/VLAN | `#29`–`#31`, `#33` |
| **`v5.0.0`** | Arti Rust + Vanguards, Hyper-V Whonix, Mode Amnésique, ETW-TI et Auto-Réponse | `#10`–`#11`, `#26`, `#28` |

---

## 1. Piste IA, Machine Learning et Fortress XDR Local (`area:ai-xdr`)

- [ ] **(`#6` · v3.1.0) Graph Neural Network (GraphSAGE ONNX) sur le Graphe Temporel :** noter des sous-graphes hétérogènes `Process -> Domain -> IP -> ASN -> JA4 -> Registry` sur CPU (< 8 ms, < 15 Mo) pour déceler les campagnes lentes et les DGA coordonnés avant leur militarisation.
- [ ] **(`#7` · v3.1.0) Compilation et signature de 4 adaptateurs QLoRA GGUF réels :** `lora-dns-net`, `lora-win-dfir`, `lora-malware-re` et `lora-devil-advocate` activables à chaud via `POST /lora-adapters` avec 0 MiB de VRAM au repos et un déterminisme JSON >= 99 %.
- [ ] **(`#8` · v3.1.0) Entraînement Adversarial et Calibration Conforme :** durcir les 4 modèles ONNX contre les DGA adversariaux par dictionnaire/Markov et n'escalader vers le LLM que dans la bande d'incertitude calibrée (ECE < 0.03).
- [ ] **(`#9` · v3.1.0) Active Learning en Boucle Fermée + RAG Hybride (BM25 + Embeddings ONNX) :** exploiter le triage humain (`ai-fortress-triage.ps1`) avec sel HMAC et recherche sémantique locale dans `rag.db` (< 15 ms).
- [ ] **(`#10` · v5.0.0) Corrélation ETW-TI / AMSI et Détection d'Injection Évasive :** détecter la mémoire `MEM_PRIVATE` RX sans fichier associé (*Sleep Mask*), vérifier en lecture l'intégrité de `ntdll.dll` et les événements Sysmon ID 7 sans casser HVCI.
- [ ] **(`#11` · v5.0.0) Moteur d'Auto-Réponse Graduelle Réversible (`XDR_RESPONSE_LEVEL=0..3`) :** quarantaine DNS temporaire dans AdGuard, blocage IP WFP et suspension réversible avec liste blanche inviolable de processus critiques et commande `xdr-unblock-all`.

---

## 2. Piste Sécurité et Confidentialité du Serveur DNS (`area:dns-privacy`)

- [ ] **(`#16` · v3.1.0) Fermeture SMHNR, Dévolution DNS et Surveillance Event Log 4946–4948 :** fixer `DisableSmartNameResolution=1`, `UseDomainNameDevolution=0` (réversible avec `-Undo`) et réparer toute altération de `hosts`, Proxy/PAC ou Pare-feu en < 5 s.
- [ ] **(`#17` · v3.1.0) Mode Temporaire pour Portails Captifs (`captive-portal.ps1`) :** ouverture contrôlée vers la passerelle DHCP avec minuteur strict obligatoire de refermeture automatique et purge des caches/sockets.
- [ ] **(`#12` · v3.5.0) Sharding Déterministe Multi-Résolveurs (HMAC + Circuits Tor Disjoints) :** répartir les domaines `eTLD+1` entre Quad9, Mullvad, DNS.SB, Wikimedia et LibreDNS sur des circuits Tor indépendants pour supprimer le point d'observation unique.
- [ ] **(`#13` · v3.5.0) Oblivious DoH (ODoH — RFC 9230) et Évaluation d'ODoQ sur Tor :** chiffrement HPKE séparant Relais et Cible + bourrage adaptatif contre le *Website Fingerprinting*.
- [ ] **(`#14` · v3.5.0) Épinglage SPKI + Négociation TLS Post-Quantique (`X25519MLKEM768` / RFC 10024) :** rejet fail-closed des certificats d'AC non épinglés et échange de clés hybride ML-KEM-768 contre l'attaque *« harvest now, decrypt later »*.
- [ ] **(`#15` · v3.5.0) Anti-Rebinding DNS et Cache Lissé dans `doh-tor-bridge.js` :** bloquer les réponses binaires renvoyant des IP privées pour des domaines publics sous le profil `tor` et lisser la cadence des TTL.
- [ ] **(`#18` · v3.5.0) Encrypted Client Hello (ECH) de Bout en Bout et Liste Dynamique DoH/DoQ :** transmission intégrale des enregistrements `HTTPS/SVCB` et mise à jour vérifiée des IP DoH bloquées IPv4/IPv6.
- [ ] **(`#19` · v3.5.0) DNS Leurre de 2e Génération :** sessions web + CDN corrélées, profil circadien jour/nuit et graine CSPRNG unique par hôte.

---

## 3. Piste Snort IDS et NIDS Nouvelle Génération (`area:snort-ids`)

- [ ] **(`#20` · v3.1.0) Extension des Règles + Suite PCAP Hors Ligne en CI :** profils (`strict`/`balanced`/`soc-hunt`), détection d'usurpation ARP/DHCP et vérification 100 % automatisée des déclenchements avec des PCAP de test sans toucher au réseau.
- [ ] **(`#23` · v3.1.0) Pipeline Bidirectionnel Snort ↔ Fortress XDR ↔ AdGuard :** attribuer chaque alerte `alert.ids` à son `PID` + processus + historique DNS via Sysmon ID 3 et joindre le verdict XDR aux notifications `ntfy`.
- [ ] **(`#24` · v3.1.0) Outil de Mise à Jour des Règles Communautaires (ET Open / Community) via Tor :** téléchargement vérifié par SOCKS5, validation obligatoire `snort.exe -T` sur copie temporaire et rollback automatique en cas d'anomalie.
- [ ] **(`#21` · v4.0.0) Migration/Coexistence avec Snort 3 (Win64 Npcap) :** moteur multithread, inspecteurs modernes DNS/TLS, scripting Lua et sortie `alert_json` directe vers le XDR.
- [ ] **(`#22` · v4.0.0) Suricata 7/8 (Linux / Passerelle / Hyper-V) avec JA4 Natif et EVE JSON → XDR :** capture `AF_PACKET`, `ja4-fingerprints: yes`, règles TLS sans SNI et connecteur `xdr_suricata_eve.py`.

---

## 4. Piste Noyau, Anti-Forensique et Compartimentation Maximale (`area:kernel-hardening`)

- [ ] **(`#25` · v4.0.0) Killswitch Natif Noyau Windows Filtering Platform (WFP `default-deny`) :** sous-couche réversible n'autorisant que loopback `:53`/`:18443`, `tor.exe`/`unbound.exe` et une liste blanche signée de processus.
- [ ] **(`#27` · v4.0.0) Horloge Anonyme (NTS / `sdwdate` sur Tor), NCSI Passif et Anti-Forensique :** supprimer NTP en clair (`time.windows.com`) et les sondes NCSI, désactiver `hiberfil.sys`, activer `ClearPageFileAtShutdown` et auditer la randomisation MAC Wi-Fi.
- [ ] **(`#26` · v5.0.0) Moteur Tor en Rust (`Arti` 2.x) + `Vanguards` Natif + Chiffrement CGO :** backend sûr en mémoire `-TorEngine arti` avec protection native contre la découverte des Entry Guards.
- [ ] **(`#28` · v5.0.0) Passerelle Compartimentée Hyper-V de type Whonix + Profil Amnésique RAM-Only :** micro-VM passerelle isolée sans route physique directe depuis Windows et volume RAM chiffré à zéro écriture sur SSD/NVMe.

---

## 5. Piste Chaîne Logistique, Moindre Privilège et Observabilité (`area:supply-chain`, `area:observability`)

- [ ] **(`#32` · v3.1.0) Tableau de Bord Web Local Zéro Télémétrie (`127.0.0.1`) + Prometheus + `fortress-status.ps1` :** console visuelle unifiée authentifiée par Bearer (latences DNS/Tor, ONNX/LLM/VRAM, graphe Kill-Chain et alertes Snort) sans aucune connexion externe.
- [ ] **(`#29` · v4.5.0) Comptes Virtuels `NT SERVICE`, Scripts `AllSigned` (TPM/DPAPI) et Manifeste HMAC-SHA256 :** retirer `-ExecutionPolicy Bypass` des tâches planifiées et protéger le manifeste contre toute régénération malveillante.
- [ ] **(`#30` · v4.5.0) Vérification GPG Tor + Node SHASUMS + SBOM CycloneDX + Builds Reproductibles + OpenSSF Scorecard ≥ 9.0 :** empaquetage déterministe bit à bit avec attestation SLSA et SBOM joint à chaque Release.
- [ ] **(`#31` · v4.5.0) Fuzzing Continu (DNS / SOCKS5 / API XDR) et CI End-to-End sous Windows Sandbox (`.wsb`) :** 10 000+ paquets malformés et cycle propre installation → vérification → désinstallation.
- [ ] **(`#33` · v4.5.0) Parité Native Linux (`systemd` Durci + eBPF/LSM) et Passerelle OpenWrt/VLAN :** capture transparente `DNAT :53` par VLAN (Principal, Invités, IoT/Smart TV) et isolation par `cgroup`/`UID`.

---

## Décisions Écartées ou Cadrées par Conception

- **Blocage global aveugle de QUIC `443/UDP` :** casse HTTP/3 et les appels vidéo légitimes ; seul `443/UDP` vers les IP DoH publiques connues et `853/UDP` (DoQ) sont bloqués, le contrôle granulaire par processus étant réservé à WFP (`#25`).
- **Double VPN commercial sur Tor sans compartimentation :** introduit un tiers centralisé et de la latence sans dépasser un circuit Tor à 3 sauts + Sharding/ODoH.
- **Altération de DLL Windows signées (`ServiceDll` / `ipnathlp.dll.disabled`) :** définitivement écartée pour préserver la sécurité et la stabilité après Windows Update.
