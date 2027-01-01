# 🗺️ Roadmap Generale e Ricerca Approfondita: Fortezza DNS + XDR (`v3.0.0 → v5.0.0`)

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Principio guida:** nessuna versione avanza per estetica o promesse vuote. Ogni traguardo viene rilasciato solo quando i relativi criteri di uscita dispongono di verifica automatizzata in CI, test di regressione e validazione reale dal vivo (`scripts/test_fortress.ps1`), senza promettere garanzie false oltre [docs/LIMITS.it.md](LIMITS.it.md).

## Stato Attuale Consegnato (`v3.0.0` sull'evoluzione `2.2.10 → 2.3.0 → 3.0.0`)

Sulla base blindata ereditata da `2.2.10` e `2.3.0`, la release **`v3.0.0`** consolida un'architettura unificata a 6 livelli già operativa e verificata in produzione:

- **Nucleo DNS, Tor, Unbound e Anti-Fughe:** AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 h RAM, PSL reale), ponte `doh-tor-bridge.js` (*EDNS0 Padding* 128 B RFC 8467, `IsolateSOCKSAuth`, rotazione reattiva), **Unbound ricorsivo** (`privacy`, anti-rebinding), failsafe *fail-closed* predefinito, Watchdog v3.1 scaglionato, `ControlPort` con `CookieAuthentication 1`, DPAPI in `.env` e pulizia automatica degli ACE residui (`S-1-5-21-...`).
- **AI DNS Sentinel + Fortress XDR Locale v4.5.2:** 18 segnali DNS locali (`ai_dns_features.js`, baseline, allowlist), API loopback `127.0.0.1:18443` con Bearer 256-bit, **4 modelli ONNX**, **400 regole Sigma**, **YARA lazy**, **Sysmon nativo `wevtapi.dll`**, **JA4 in streaming (`tshark`)**, **DNS Bypass (Sysmon 3 vs 22 + cache `Dnscache`)**, **Memscan RWX HVCI**, **Grafo Temporale anti-FP** e **LLM 8B su richiesta** (`Foundation-Sec-8B` + **Avvocato del Diavolo**, pulizia degli orfani e **0 MiB VRAM a riposo**).
- **Snort 2.9.20 Win64 IDS ampliato a 76 regole:** rilevamento passivo Npcap in coesistenza con WinDivert a copertura di fughe DNS/DoT/DoQ/DoH, DNS tunneling, fuga `.onion`, C2 moderno (Cobalt Strike/Sliver/IRC), movimento laterale (WinRM/WMI/SMB/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`), avvisi `ntfy` DPAPI via Tor fail-closed e invio diretto verso XDR.
- **Qualità e Supply Chain:** **174 test automatizzati** (`140` guard + `11` IA + `3` admin + `20` XDR pytest), CI 7/7 su Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, `gitleaks` sulla cronologia completa, documentazione in 12 lingue e SLSA Provenance nelle Release.

---

## Architettura Evolutiva (`v3.0.0 → v5.0.0`)

```mermaid
flowchart LR
    V30["v3.0.0 Attuale<br/>DNS+Tor+Unbound<br/>XDR v4.5.2 + Snort 76"] --> V31["v3.1.0<br/>GNN ONNX + 4 QLoRA<br/>Snort-XDR + SMHNR + Pannello"]
    V31 --> V35["v3.5.0<br/>Sharding Multi-DoH<br/>ODoH + SPKI + PQ + ECH"]
    V35 --> V40["v4.0.0<br/>WFP Killswitch + Snort 3<br/>Suricata JA4 + Anti-Forense"]
    V40 --> V45["v4.5.0<br/>AllSigned + HMAC-DPAPI<br/>SBOM + Fuzzing + Linux/VLAN"]
    V45 --> V50["v5.0.0<br/>Arti Rust + Vanguards<br/>Hyper-V Whonix + SOC Locale"]
```

---

## Mappa delle Milestone e 28 RFC Issue su GitHub

Tutti gli assi di ricerca approfondita sono registrati come **28 Issue RFC (`#6`–`#33`)** raggruppate in **5 Milestone** e sincronizzabili con GitHub Projects v2 mediante `tools/sync-github-project.ps1`:

| Milestone | Focus principale | Issue RFC incluse |
| :--- | :--- | :--- |
| **`v3.1.0`** | IA/XDR Next-Gen, Pipeline Snort↔XDR, SMHNR e Osservabilità Loopback | `#6`–`#9`, `#16`–`#17`, `#20`, `#23`–`#24`, `#32` |
| **`v3.5.0`** | Anonimato DNS Distribuito, ODoH RFC 9230, Post-Quantistico ed ECH | `#12`–`#15`, `#18`–`#19` |
| **`v4.0.0`** | Killswitch WFP nel Kernel, Snort 3 / Suricata 7–8 JA4 e Anti-Forense | `#21`–`#22`, `#25`, `#27` |
| **`v4.5.0`** | Privilegi Minimi (`AllSigned` / `NT SERVICE`), Supply Chain SLSA/SBOM e Linux/VLAN | `#29`–`#31`, `#33` |
| **`v5.0.0`** | Arti Rust + Vanguards, Hyper-V Whonix, Modalità Amnesica, ETW-TI e Auto-Risposta | `#10`–`#11`, `#26`, `#28` |

---

## 1. Track IA, Machine Learning e Fortress XDR Locale (`area:ai-xdr`)

- [ ] **(`#6` · v3.1.0) Graph Neural Network (GraphSAGE ONNX) sul Grafo Temporale:** assegnare punteggi a sottografi eterogenei `Process -> Domain -> IP -> ASN -> JA4 -> Registry` su CPU (< 8 ms, < 15 MB) per individuare campagne lente e DGA coordinati prima della weaponizzazione.
- [ ] **(`#7` · v3.1.0) Compilazione e firma di 4 adattatori QLoRA GGUF reali:** `lora-dns-net`, `lora-win-dfir`, `lora-malware-re` e `lora-devil-advocate` attivabili a caldo via `POST /lora-adapters` con 0 MiB VRAM a riposo e determinismo JSON >= 99%.
- [ ] **(`#8` · v3.1.0) Addestramento Avversariale e Calibrazione Conformal:** irrobustire i 4 modelli ONNX contro DGA a dizionario/Markov avversariali e scalare all'LLM unicamente nella fascia di incertezza calibrata (ECE < 0.03).
- [ ] **(`#9` · v3.1.0) Active Learning a Ciclo Chiuso + RAG Ibrido (BM25 + Embeddings ONNX):** sfruttare il triage umano (`ai-fortress-triage.ps1`) con sale HMAC e ricerca semantica locale su `rag.db` (< 15 ms).
- [ ] **(`#10` · v5.0.0) Correlazione ETW-TI / AMSI e Rilevamento di Iniezione Evasiva:** individuare memoria `MEM_PRIVATE` RX senza file su disco (*Sleep Mask*), verifica in lettura di `ntdll.dll` ed eventi Sysmon ID 7 senza compromettere HVCI.
- [ ] **(`#11` · v5.0.0) Motore di Auto-Risposta Graduale Reversibile (`XDR_RESPONSE_LEVEL=0..3`):** quarantena DNS temporanea su AdGuard, blocco IP WFP e sospensione reversibile con whitelist inviolabile dei processi critici e comando `xdr-unblock-all`.

---

## 2. Track Sicurezza e Privacy del Server DNS (`area:dns-privacy`)

- [ ] **(`#16` · v3.1.0) Chiusura SMHNR, Devoluzione DNS e Sorveglianza Event Log 4946–4948:** impostare `DisableSmartNameResolution=1`, `UseDomainNameDevolution=0` (reversibile con `-Undo`) e riparare alterazioni di `hosts`, Proxy/PAC o Firewall in < 5 s.
- [ ] **(`#17` · v3.1.0) Modalità Temporanea per Captive Portal (`captive-portal.ps1`):** apertura controllata verso il gateway DHCP con timer rigido obbligatorio di chiusura automatica e svuotamento cache/socket.
- [ ] **(`#12` · v3.5.0) Sharding Deterministico Multi-Risolutore (HMAC + Circuiti Tor Disgiunti):** distribuire i domini `eTLD+1` tra Quad9, Mullvad, DNS.SB, Wikimedia e LibreDNS su circuiti Tor indipendenti per eliminare il singolo punto di osservazione.
- [ ] **(`#13` · v3.5.0) Oblivious DoH (ODoH — RFC 9230) e Valutazione ODoQ su Tor:** cifratura HPKE separando Relay e Target + padding adattivo contro il *Website Fingerprinting*.
- [ ] **(`#14` · v3.5.0) Pinning SPKI + Negoziazione TLS Post-Quantistica (`X25519MLKEM768` / RFC 10024):** rifiuto fail-closed per certificati di CA non fissati e scambio ibrido ML-KEM-768 contro *"harvest now, decrypt later"*.
- [ ] **(`#15` · v3.5.0) Anti-Rebinding DNS e Cache Regolarizzata in `doh-tor-bridge.js`:** bloccare risposte binarie con IP privati per domini pubblici nel profilo `tor` e regolarizzare la cadenza dei TTL.
- [ ] **(`#18` · v3.5.0) Encrypted Client Hello (ECH) End-to-End e Lista Dinamica DoH/DoQ:** passaggio integrale dei record `HTTPS/SVCB` e aggiornamento verificato degli IP DoH bloccati IPv4/IPv6.
- [ ] **(`#19` · v3.5.0) Traffico Esca DNS di 2ª Generazione:** sessioni correlate web + CDN, profilo circadiano giorno/notte e seme CSPRNG univoco per host.

---

## 3. Track Snort IDS e NIDS di Nuova Generazione (`area:snort-ids`)

- [ ] **(`#20` · v3.1.0) Espansione Regole + Suite PCAP Offline in CI:** profili (`strict`/`balanced`/`soc-hunt`), rilevamento ARP/DHCP spoofing e verifica di attivazione 100% automatizzata con PCAP di prova senza toccare la rete.
- [ ] **(`#23` · v3.1.0) Pipeline Bidirezionale Snort ↔ Fortress XDR ↔ AdGuard:** attribuire ogni avviso `alert.ids` al rispettivo `PID` + processo + storico DNS tramite Sysmon ID 3 e allegare il verdetto XDR nelle notifiche `ntfy`.
- [ ] **(`#24` · v3.1.0) Aggiornatore di Regole Comunitarie (ET Open / Community) via Tor:** download verificato tramite SOCKS5, validazione obbligatoria `snort.exe -T` su copia temporanea e rollback automatico in caso di anomalie.
- [ ] **(`#21` · v4.0.0) Migrazione/Coesistenza con Snort 3 (Win64 Npcap):** motore multi-thread, ispettori moderni DNS/TLS, scripting Lua e output `alert_json` diretto verso XDR.
- [ ] **(`#22` · v4.0.0) Suricata 7/8 (Linux / Gateway / Hyper-V) con JA4 Nativo ed EVE JSON → XDR:** cattura `AF_PACKET`, `ja4-fingerprints: yes`, regole TLS senza SNI e connettore `xdr_suricata_eve.py`.

---

## 4. Track Kernel, Anti-Forense e Compartimentazione Massima (`area:kernel-hardening`)

- [ ] **(`#25` · v4.0.0) Killswitch Nativo nel Kernel Windows Filtering Platform (WFP `default-deny`):** sublayer reversibile che consente esclusivamente loopback `:53`/`:18443`, `tor.exe`/`unbound.exe` e allowlist firmata di processi.
- [ ] **(`#27` · v4.0.0) Ora Anonima (NTS / `sdwdate` su Tor), NCSI Passivo e Anti-Forense:** eliminare NTP in chiaro (`time.windows.com`) e sonde NCSI, disattivare `hiberfil.sys`, attivare `ClearPageFileAtShutdown` e verificare la randomizzazione MAC Wi-Fi.
- [ ] **(`#26` · v5.0.0) Motore Tor in Rust (`Arti` 2.x) + `Vanguards` Nativo + Cifratura CGO:** backend memory-safe `-TorEngine arti` con protezione nativa contro l'individuazione degli Entry Guard.
- [ ] **(`#28` · v5.0.0) Gateway Compartimentato Hyper-V stile Whonix + Profilo Amnesico RAM-Only:** micro-VM gateway isolata senza percorso fisico diretto da Windows e volume RAM cifrato con zero scritture su SSD/NVMe.

---

## 5. Track Supply Chain, Privilegi Minimi e Osservabilità (`area:supply-chain`, `area:observability`)

- [ ] **(`#32` · v3.1.0) Dashboard Web Locale Zero-Telemetry (`127.0.0.1`) + Prometheus + `fortress-status.ps1`:** console visuale unificata autenticata via Bearer (latenze DNS/Tor, ONNX/LLM/VRAM, grafo Kill-Chain e avvisi Snort) con 0 connessioni esterne.
- [ ] **(`#29` · v4.5.0) Account Virtuali `NT SERVICE`, Script `AllSigned` (TPM/DPAPI) e Manifest HMAC-SHA256:** eliminare `-ExecutionPolicy Bypass` dalle attività pianificate e proteggere il manifest contro rigenerazione malevola.
- [ ] **(`#30` · v4.5.0) Verifica GPG Tor + Node SHASUMS + SBOM CycloneDX + Build Riproducibili + OpenSSF Scorecard ≥ 9.0:** pacchettizzazione deterministica bit per bit con attestazione SLSA e SBOM allegato a ogni Release.
- [ ] **(`#31` · v4.5.0) Fuzzing Continuo (DNS / SOCKS5 / XDR API) e CI End-to-End in Windows Sandbox (`.wsb`):** oltre 10.000 pacchetti malformati e ciclo pulito installa → verifica → disinstalla.
- [ ] **(`#33` · v4.5.0) Parità Nativa Linux (`systemd` Hardened + eBPF/LSM) e Gateway OpenWrt/VLAN:** cattura trasparente `DNAT :53` per VLAN (Principale, Ospiti, IoT/Smart TV) e isolamento per `cgroup`/`UID`.

---

## Decisioni Scartate o Delimitate per Progettazione

- **Blocco globale cieco di QUIC `443/UDP`:** interrompe HTTP/3 e videochiamate legittime; si blocca solo `443/UDP` verso IP DoH pubblici noti e `853/UDP` (DoQ), lasciando il controllo granulare per processo a WFP (`#25`).
- **Doppia VPN commerciale su Tor senza compartimentazione:** aggiunge una terza parte centralizzata e latenza senza superare il circuito Tor a 3 hop + Sharding/ODoH.
- **Manipolazione di DLL firmate di Windows (`ServiceDll` / `ipnathlp.dll.disabled`):** scartata permanentemente per sicurezza e stabilità dopo Windows Update.
