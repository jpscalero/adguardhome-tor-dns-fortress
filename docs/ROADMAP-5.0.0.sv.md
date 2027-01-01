# 🗺️ Övergripande Roadmap och Djupforskning: DNS-fästning + XDR (`v3.0.0 → v5.0.0`)

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Vägledande princip:** ingen version går framåt av estetiska skäl eller tomma löften. Varje milstolpe levereras först när dess utgångskriterier har automatiserad CI-verifiering, regressionstester och verklig live-validering (`scripts/test_fortress.ps1`), utan falska garantier utanför [docs/LIMITS.sv.md](LIMITS.sv.md).

## Aktuellt Levererat Tillstånd (`v3.0.0` på utvecklingen `2.2.10 → 2.3.0 → 3.0.0`)

På den härdade grunden från `2.2.10` och `2.3.0` konsoliderar utgåvan **`v3.0.0`** en enhetlig 6-lagersarkitektur som redan är i drift och verifierad i produktion:

- **DNS-, Tor-, Unbound-kärna och Läckageskydd:** AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 h RAM, riktig PSL), bryggan `doh-tor-bridge.js` (*EDNS0 Padding* 128 B RFC 8467, `IsolateSOCKSAuth`, reaktiv rotation), **rekursiv Unbound** (`privacy`, anti-rebinding), *fail-closed* failsafe som standard, stegvis Watchdog v3.1, `ControlPort` med `CookieAuthentication 1`, DPAPI på `.env` och automatisk rensning av kvarvarande ACE:er (`S-1-5-21-...`).
- **AI DNS Sentinel + Fortress XDR Local v4.5.2:** 18 lokala DNS-signaler (`ai_dns_features.js`, baseline, tillåtelselista), loopback-API `127.0.0.1:18443` med 256-bitars Bearer, **4 ONNX-modeller**, **400 Sigma-regler**, **YARA lazy**, **inbyggd Sysmon `wevtapi.dll`**, **JA4-strömning (`tshark`)**, **DNS Bypass (Sysmon 3 mot 22 + `Dnscache`)**, **Memscan RWX HVCI**, **anti-FP Temporalgraf** och **8B LLM vid behov** (`Foundation-Sec-8B` + **Djävulens advokat**, städning av kvarlämnade processer och **0 MiB VRAM i viloläge**).
- **Snort 2.9.20 Win64 IDS utökad till 76 regler:** passiv Npcap-detektion i samexistens med WinDivert som täcker DNS/DoT/DoQ/DoH-läckor, DNS-tunneling, `.onion`-läckor, modern C2 (Cobalt Strike/Sliver/IRC), lateral rörelse (WinRM/WMI/SMB/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`), fail-closed DPAPI-`ntfy`-larm via Tor och direkt inmatning till XDR.
- **Kvalitet och Leveranskedja:** **174 automatiserade tester** (`140` guard + `11` AI + `3` admin + `20` XDR pytest), CI 7/7 på Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, `gitleaks` över hela historiken, dokumentation på 12 språk och SLSA Provenance i Releases.

---

## Utvecklingsarkitektur (`v3.0.0 → v5.0.0`)

```mermaid
flowchart LR
    V30["v3.0.0 Aktuell<br/>DNS+Tor+Unbound<br/>XDR v4.5.2 + Snort 76"] --> V31["v3.1.0<br/>GNN ONNX + 4 QLoRA<br/>Snort-XDR + SMHNR + Panel"]
    V31 --> V35["v3.5.0<br/>Multi-DoH Sharding<br/>ODoH + SPKI + PQ + ECH"]
    V35 --> V40["v4.0.0<br/>WFP Killswitch + Snort 3<br/>Suricata JA4 + Anti-forensik"]
    V40 --> V45["v4.5.0<br/>AllSigned + HMAC-DPAPI<br/>SBOM + Fuzzing + Linux/VLAN"]
    V45 --> V50["v5.0.0<br/>Arti Rust + Vanguards<br/>Hyper-V Whonix + Lokal SOC"]
```

---

## Karta över Milestones och 28 RFC-ärenden på GitHub

Alla spår inom djupforskningen finns registrerade som **28 RFC-ärenden (`#6`–`#33`)** grupperade i **5 Milestones** och synkroniserbara med GitHub Projects v2 via `tools/sync-github-project.ps1`:

| Milestone | Huvudfokus | Inkluderade RFC-ärenden |
| :--- | :--- | :--- |
| **`v3.1.0`** | Nästa generations AI/XDR, Snort↔XDR-pipeline, SMHNR och Loopback-observerbarhet | `#6`–`#9`, `#16`–`#17`, `#20`, `#23`–`#24`, `#32` |
| **`v3.5.0`** | Distribuerad DNS-anonymitet, ODoH RFC 9230, Postkvantkryptografi och ECH | `#12`–`#15`, `#18`–`#19` |
| **`v4.0.0`** | Kärnbaserad WFP Killswitch, Snort 3 / Suricata 7–8 JA4 och Anti-forensik | `#21`–`#22`, `#25`, `#27` |
| **`v4.5.0`** | Minsta privilegium (`AllSigned` / `NT SERVICE`), SLSA/SBOM-leveranskedja och Linux/VLAN | `#29`–`#31`, `#33` |
| **`v5.0.0`** | Arti Rust + Vanguards, Hyper-V Whonix, Amnestiskt läge, ETW-TI och Auto-respons | `#10`–`#11`, `#26`, `#28` |

---

## 1. Spår AI, Maskininlärning och Fortress XDR Local (`area:ai-xdr`)

- [ ] **(`#6` · v3.1.0) Graph Neural Network (GraphSAGE ONNX) på Temporalgrafen:** poängsätta heterogena delgrafer `Process -> Domain -> IP -> ASN -> JA4 -> Registry` på CPU (< 8 ms, < 15 MB) för att upptäcka långsamma kampanjer och koordinerad DGA innan de vapeniseras.
- [ ] **(`#7` · v3.1.0) Kompilering och signering av 4 riktiga QLoRA GGUF-adaptrar:** `lora-dns-net`, `lora-win-dfir`, `lora-malware-re` och `lora-devil-advocate` som kan aktiveras direkt via `POST /lora-adapters` med 0 MiB VRAM i viloläge och JSON-determinism >= 99 %.
- [ ] **(`#8` · v3.1.0) Adversariell Träning och Conformal-kalibrering:** härda de 4 ONNX-modellerna mot adversariella ordliste-/Markov-DGA:er och eskalera till LLM endast inom det kalibrerade osäkerhetsbandet (ECE < 0.03).
- [ ] **(`#9` · v3.1.0) Sluten Active Learning-loop + Hybrid-RAG (BM25 + ONNX-embeddings):** nyttja mänsklig triage (`ai-fortress-triage.ps1`) med HMAC-salt och lokal semantisk sökning i `rag.db` (< 15 ms).
- [ ] **(`#10` · v5.0.0) ETW-TI / AMSI-korrelation och Detektion av Undvikande Injektion:** upptäcka `MEM_PRIVATE` RX-minne utan diskbackning (*Sleep Mask*), skrivskyddad verifiering av `ntdll.dll` samt Sysmon ID 7-händelser utan att bryta HVCI.
- [ ] **(`#11` · v5.0.0) Stegvis Reversibel Auto-responsmotor (`XDR_RESPONSE_LEVEL=0..3`):** tillfällig DNS-karantän i AdGuard, WFP IP-blockering och reversibel processpausning med orubblig tillåtelselista för kritiska processer och knappen `xdr-unblock-all`.

---

## 2. Spår DNS-serversäkerhet och Integritet (`area:dns-privacy`)

- [ ] **(`#16` · v3.1.0) SMHNR-stängning, DNS Devolution och Övervakning av Event Log 4946–4948:** sätta `DisableSmartNameResolution=1`, `UseDomainNameDevolution=0` (reversibelt med `-Undo`) samt reparera manipulation av `hosts`, Proxy/PAC eller Brandvägg på < 5 s.
- [ ] **(`#17` · v3.1.0) Temporärt Läge för Kaptiva Portaler (`captive-portal.ps1`):** kontrollerad öppning mot DHCP-gateway med obligatorisk hård timer för autostängning samt rensning av cachar/sockets.
- [ ] **(`#12` · v3.5.0) Deterministisk Multi-Resolver-sharding (HMAC + Disjunkta Tor-kretsar):** fördela `eTLD+1`-domäner mellan Quad9, Mullvad, DNS.SB, Wikimedia och LibreDNS över oberoende Tor-kretsar för att eliminera en enskild observationspunkt.
- [ ] **(`#13` · v3.5.0) Oblivious DoH (ODoH — RFC 9230) och Utvärdering av ODoQ över Tor:** HPKE-kryptering som separerar Relay och Target + adaptiv padding mot *Website Fingerprinting*.
- [ ] **(`#14` · v3.5.0) SPKI-pinning + Postkvant TLS-förhandling (`X25519MLKEM768` / RFC 10024):** fail-closed-avvisning av opinnade CA-certifikat samt hybridutbyte med ML-KEM-768 mot *"harvest now, decrypt later"*.
- [ ] **(`#15` · v3.5.0) DNS Anti-Rebinding och Utjämnad Cache i `doh-tor-bridge.js`:** blockera binära svar med privata IP-adresser för publika domäner i profil `tor` och jämna ut TTL-kadensen.
- [ ] **(`#18` · v3.5.0) End-to-End Encrypted Client Hello (ECH) och Dynamisk DoH/DoQ-lista:** fullständig vidarebefordran av `HTTPS/SVCB`-poster och verifierad uppdatering av blockerade IPv4/IPv6-DoH-IP:er.
- [ ] **(`#19` · v3.5.0) 2:a Generationens Decoy DNS:** korrelerade webb- + CDN-sessioner, dygnsprofil (dag/natt) och unikt CSPRNG-frö per värd.

---

## 3. Spår Snort IDS och Nästa Generations NIDS (`area:snort-ids`)

- [ ] **(`#20` · v3.1.0) Regelutökning + Offline PCAP-svit i CI:** profiler (`strict`/`balanced`/`soc-hunt`), detektion av ARP/DHCP-spoofing och 100 % automatiserad triggerverifiering med test-PCAP:er utan nätverkspåverkan.
- [ ] **(`#23` · v3.1.0) Dubbelriktad Pipeline Snort ↔ Fortress XDR ↔ AdGuard:** koppla varje `alert.ids`-larm till rätt `PID` + process + DNS-historik via Sysmon ID 3 och bifoga XDR-bedömningen i `ntfy`-aviseringarna.
- [ ] **(`#24` · v3.1.0) Uppdaterare för Community-regler (ET Open / Community) via Tor:** verifierad nedladdning över SOCKS5, obligatorisk validering med `snort.exe -T` på tillfällig kopia och automatisk återställning vid avvikelser.
- [ ] **(`#21` · v4.0.0) Migration/Samexistens med Snort 3 (Win64 Npcap):** flertrådad motor, moderna DNS/TLS-inspektörer, Lua-skriptning och direkt `alert_json`-utdata mot XDR.
- [ ] **(`#22` · v4.0.0) Suricata 7/8 (Linux / Gateway / Hyper-V) med Inbyggd JA4 och EVE JSON → XDR:** `AF_PACKET`-insamling, `ja4-fingerprints: yes`, TLS-regler utan SNI och anslutaren `xdr_suricata_eve.py`.

---

## 4. Spår Kärna, Anti-forensik och Maximal Kompartmentalisering (`area:kernel-hardening`)

- [ ] **(`#25` · v4.0.0) Inbyggd Kärnbaserad Windows Filtering Platform Killswitch (WFP `default-deny`):** reversibelt sublager som enbart tillåter loopback `:53`/`:18443`, `tor.exe`/`unbound.exe` samt signerad tillåtelselista för processer.
- [ ] **(`#27` · v4.0.0) Anonym Tid (NTS / `sdwdate` över Tor), Passiv NCSI och Anti-forensik:** eliminera okrypterad NTP (`time.windows.com`) och NCSI-prober, inaktivera `hiberfil.sys`, aktivera `ClearPageFileAtShutdown` och granska Wi-Fi MAC-slumpning.
- [ ] **(`#26` · v5.0.0) Tor-motor i Rust (`Arti` 2.x) + Inbyggd `Vanguards` + CGO-kryptering:** minnessäker backend `-TorEngine arti` med inbyggt skydd mot upptäckt av Entry Guards.
- [ ] **(`#28` · v5.0.0) Kompartmentaliserad Whonix-liknande Hyper-V-gateway + Amnestisk RAM-Only-profil:** isolerad gateway-micro-VM utan direkt fysisk väg från Windows samt krypterad RAM-volym med noll skrivningar till SSD/NVMe.

---

## 5. Spår Leveranskedja, Minsta Privilegium och Observerbarhet (`area:supply-chain`, `area:observability`)

- [ ] **(`#32` · v3.1.0) Lokal Zero-Telemetry Webbpanel (`127.0.0.1`) + Prometheus + `fortress-status.ps1`:** enhetlig visuell konsol skyddad med Bearer-autentisering (DNS/Tor-latenser, ONNX/LLM/VRAM, Kill-Chain-graf och Snort-larm) med 0 externa anslutningar.
- [ ] **(`#29` · v4.5.0) Virtuella `NT SERVICE`-konton, `AllSigned`-skript (TPM/DPAPI) och HMAC-SHA256-manifest:** ta bort `-ExecutionPolicy Bypass` från schemalagda uppgifter och skydda manifestet mot skadlig återskapning.
- [ ] **(`#30` · v4.5.0) Tor GPG-verifiering + Node SHASUMS + CycloneDX SBOM + Reproducerbara Byggen + OpenSSF Scorecard ≥ 9.0:** bit-för-bit-deterministisk paketering med SLSA-attestering och bifogad SBOM vid varje Release.
- [ ] **(`#31` · v4.5.0) Kontinuerlig Fuzzing (DNS / SOCKS5 / XDR API) och End-to-End CI i Windows Sandbox (`.wsb`):** 10 000+ felformaterade paket och ren cykel installera → verifiera → avinstallera.
- [ ] **(`#33` · v4.5.0) Inbyggd Linux-paritet (`systemd` Hardened + eBPF/LSM) och OpenWrt/VLAN-gateway:** transparent `DNAT :53`-fångst per VLAN (Huvud, Gäst, IoT/Smart TV) och isolering per `cgroup`/`UID`.

---

## Designbeslut som Förkastats eller Avgränsats

- **Blind global blockering av QUIC `443/UDP`:** bryter HTTP/3 och legitima videosamtal; endast `443/UDP` mot kända publika DoH-IP och `853/UDP` (DoQ) blockeras, medan finkornig processkontroll överlåts till WFP (`#25`).
- **Dubbel kommersiell VPN över Tor utan kompartmentalisering:** introducerar en centraliserad tredje part och högre latens utan att överträffa en 3-hopps Tor-krets + Sharding/ODoH.
- **Manipulation av signerade Windows-DLL-filer (`ServiceDll` / `ipnathlp.dll.disabled`):** permanent förkastat av säkerhets- och stabilitetsskäl efter Windows Update.
