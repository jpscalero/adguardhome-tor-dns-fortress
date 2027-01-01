# 🗺️ Główny Plan Rozwoju i Badania Zaawansowane: Forteca DNS + XDR (`v3.0.0 → v5.0.0`)

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Zasada przewodnia:** żadna wersja nie powstaje z powodów estetycznych ani pustych obietnic. Każdy kamień milowy jest publikowany dopiero wtedy, gdy jego kryteria wyjścia mają zautomatyzowaną weryfikację w CI, testy regresji oraz rzeczywistą walidację na żywo (`scripts/test_fortress.ps1`), bez obiecywania fałszywych gwarancji wykraczających poza [docs/LIMITS.pl.md](LIMITS.pl.md).

## Obecny Stan Wdrożony (`v3.0.0` na bazie ewolucji `2.2.10 → 2.3.0 → 3.0.0`)

Na utwardzonym fundamencie odziedziczonym po wersjach `2.2.10` i `2.3.0`, wydanie **`v3.0.0`** konsoliduje zunifikowaną 6-warstwową architekturę w pełni operacyjną i zweryfikowaną w środowisku produkcyjnym:

- **Rdzeń DNS, Tor, Unbound i Ochrona przed Wyciekami:** AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 h w RAM, prawdziwa PSL), mostek `doh-tor-bridge.js` (*EDNS0 Padding* 128 B RFC 8467, `IsolateSOCKSAuth`, reaktywna rotacja), **rekurencyjny Unbound** (`privacy`, anti-rebinding), domyślny failsafe *fail-closed*, stopniowany Watchdog v3.1, `ControlPort` z `CookieAuthentication 1`, DPAPI w `.env` oraz automatyczne czyszczenie rezydualnych wpisów ACE (`S-1-5-21-...`).
- **AI DNS Sentinel + Fortress XDR Local v4.5.2:** 18 lokalnych sygnałów DNS (`ai_dns_features.js`, baseline, allowlist), API loopback `127.0.0.1:18443` z tokenem Bearer 256-bit, **4 modele ONNX**, **400 reguł Sigma**, **leniwe YARA**, **natywny Sysmon `wevtapi.dll`**, **strumieniowy JA4 (`tshark`)**, **DNS Bypass (Sysmon 3 vs 22 + pamięć podręczna `Dnscache`)**, **Memscan RWX HVCI**, **Graf Czasowy anty-FP** oraz **LLM 8B na żądanie** (`Foundation-Sec-8B` + **Adwokat Diabła**, czyszczenie osieroconych procesów i **0 MiB VRAM w spoczynku**).
- **Snort 2.9.20 Win64 IDS rozszerzony do 76 reguł:** pasywne wykrywanie przez Npcap współistniejące z WinDivert, obejmujące wycieki DNS/DoT/DoQ/DoH, DNS tunneling, wycieki `.onion`, nowoczesne C2 (Cobalt Strike/Sliver/IRC), ruch boczny (WinRM/WMI/SMB/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`), powiadomienia `ntfy` DPAPI przez Tor fail-closed oraz bezpośrednie zasilanie XDR.
- **Jakość i Supply Chain:** **174 testy automatyczne** (`140` guard + `11` AI + `3` admin + `20` XDR pytest), CI 7/7 na Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, `gitleaks` na pełnej historii, dokumentacja w 12 językach oraz SLSA Provenance w wydaniach.

---

## Architektura Ewolucyjna (`v3.0.0 → v5.0.0`)

```mermaid
flowchart LR
    V30["v3.0.0 Obecna<br/>DNS+Tor+Unbound<br/>XDR v4.5.2 + Snort 76"] --> V31["v3.1.0<br/>GNN ONNX + 4 QLoRA<br/>Snort-XDR + SMHNR + Panel"]
    V31 --> V35["v3.5.0<br/>Sharding Multi-DoH<br/>ODoH + SPKI + PQ + ECH"]
    V35 --> V40["v4.0.0<br/>WFP Killswitch + Snort 3<br/>Suricata JA4 + Antyforensyka"]
    V40 --> V45["v4.5.0<br/>AllSigned + HMAC-DPAPI<br/>SBOM + Fuzzing + Linux/VLAN"]
    V45 --> V50["v5.0.0<br/>Arti Rust + Vanguards<br/>Hyper-V Whonix + Lokalny SOC"]
```

---

## Mapa Kamieni Milowych i 28 Zgłoszeń RFC na GitHubie

Wszystkie kierunki zaawansowanych badań zostały zarejestrowane jako **28 zgłoszeń RFC (`#6`–`#33`)** pogrupowanych w **5 Kamieni Milowych (Milestones)** i możliwych do synchronizacji z GitHub Projects v2 za pomocą `tools/sync-github-project.ps1`:

| Milestone | Główny zakres | Powiązane zgłoszenia RFC |
| :--- | :--- | :--- |
| **`v3.1.0`** | AI/XDR Next-Gen, Pipeline Snort↔XDR, SMHNR i Obserwowalność Loopback | `#6`–`#9`, `#16`–`#17`, `#20`, `#23`–`#24`, `#32` |
| **`v3.5.0`** | Rozproszona Anonimowość DNS, ODoH RFC 9230, Postkwantowy TLS i ECH | `#12`–`#15`, `#18`–`#19` |
| **`v4.0.0`** | Killswitch WFP w Jądrze, Snort 3 / Suricata 7–8 JA4 i Antyforensyka | `#21`–`#22`, `#25`, `#27` |
| **`v4.5.0`** | Najmniejsze Uprawnienia (`AllSigned` / `NT SERVICE`), Supply Chain SLSA/SBOM i Linux/VLAN | `#29`–`#31`, `#33` |
| **`v5.0.0`** | Arti Rust + Vanguards, Hyper-V Whonix, Tryb Amnezyjny, ETW-TI i Autoreakcja | `#10`–`#11`, `#26`, `#28` |

---

## 1. Ścieżka AI, Machine Learning i Lokalny Fortress XDR (`area:ai-xdr`)

- [ ] **(`#6` · v3.1.0) Graph Neural Network (GraphSAGE ONNX) na Grafie Czasowym:** ocenianie heterogenicznych podgrafów `Process -> Domain -> IP -> ASN -> JA4 -> Registry` na CPU (< 8 ms, < 15 MB) w celu wykrywania powolnych kampanii i skoordynowanych DGA przed fazą uzbrojenia.
- [ ] **(`#7` · v3.1.0) Kompilacja i podpisanie 4 rzeczywistych adapterów QLoRA GGUF:** `lora-dns-net`, `lora-win-dfir`, `lora-malware-re` oraz `lora-devil-advocate` przełączane w locie przez `POST /lora-adapters` przy 0 MiB VRAM w spoczynku i determinizmie JSON >= 99%.
- [ ] **(`#8` · v3.1.0) Trening Adwersarialny i Kalibracja Konformalna:** utwardzenie 4 modeli ONNX wobec adwersarialnych słownikowych/Markowa DGA i eskalacja do LLM wyłącznie w skalibrowanym paśmie niepewności (ECE < 0.03).
- [ ] **(`#9` · v3.1.0) Active Learning w Pętli Zamkniętej + Hybrydowy RAG (BM25 + Embeddingi ONNX):** wykorzystanie ludzkiego triażu (`ai-fortress-triage.ps1`) z solą HMAC oraz lokalnego wyszukiwania semantycznego w `rag.db` (< 15 ms).
- [ ] **(`#10` · v5.0.0) Korelacja ETW-TI / AMSI i Wykrywanie Evasive Injection:** wykrywanie pamięci `MEM_PRIVATE` RX bez odwzorowania na dysku (*Sleep Mask*), weryfikacja w trybie tylko do odczytu `ntdll.dll` oraz zdarzenia Sysmon ID 7 bez naruszania HVCI.
- [ ] **(`#11` · v5.0.0) Silnik Stopniowej Odwracalnej Autoreakcji (`XDR_RESPONSE_LEVEL=0..3`):** tymczasowa kwarantanna DNS w AdGuard, blokada IP w WFP oraz odwracalne zawieszanie procesów z nienaruszalną białą listą procesów krytycznych i przyciskiem `xdr-unblock-all`.

---

## 2. Ścieżka Bezpieczeństwa i Prywatności Serwera DNS (`area:dns-privacy`)

- [ ] **(`#16` · v3.1.0) Zamknięcie SMHNR, Dewolucji DNS i Monitoring Event Log 4946–4948:** ustawienie `DisableSmartNameResolution=1`, `UseDomainNameDevolution=0` (odwracalne przez `-Undo`) i naprawa manipulacji plikami `hosts`, Proxy/PAC lub zaporą w < 5 s.
- [ ] **(`#17` · v3.1.0) Tryb Tymczasowy dla Portali Przechwytujących (`captive-portal.ps1`):** kontrolowane otwarcie ruchu do bramy DHCP z obowiązkowym twardym timerem automatycznego zamknięcia i czyszczeniem pamięci podręcznej/gniazd.
- [ ] **(`#12` · v3.5.0) Deterministyczny Sharding Wieloresolverowy (HMAC + Rozłączne Obwody Tor):** rozdzielanie domen `eTLD+1` pomiędzy Quad9, Mullvad, DNS.SB, Wikimedia i LibreDNS po niezależnych obwodach Tor, aby wyeliminować pojedynczy punkt obserwacji.
- [ ] **(`#13` · v3.5.0) Oblivious DoH (ODoH — RFC 9230) i Ewaluacja ODoQ przez Tor:** szyfrowanie HPKE rozdzielające Relay i Target + adaptacyjny padding przeciwko *Website Fingerprinting*.
- [ ] **(`#14` · v3.5.0) Przypinanie SPKI + Postkwantowa Negocjacja TLS (`X25519MLKEM768` / RFC 10024):** odrzucanie fail-closed dla nieprzypiętych certyfikatów CA oraz hybrydowa wymiana kluczy ML-KEM-768 chroniąca przed *"harvest now, decrypt later"*.
- [ ] **(`#15` · v3.5.0) Ochrona Anti-Rebinding DNS i Wygładzona Pamięć Podręczna w `doh-tor-bridge.js`:** blokowanie binarnych odpowiedzi zawierających prywatne adresy IP dla domen publicznych w profilu `tor` oraz wygładzanie kadencji TTL.
- [ ] **(`#18` · v3.5.0) Encrypted Client Hello (ECH) End-to-End i Dynamiczna Lista DoH/DoQ:** pełne przekazywanie rekordów `HTTPS/SVCB` oraz zweryfikowana aktualizacja blokowanych adresów IP DoH dla IPv4/IPv6.
- [ ] **(`#19` · v3.5.0) Ruch Wabikowy DNS 2. Generacji:** skorelowane sesje web + CDN, dobowy profil dzień/noc oraz unikalne ziarno CSPRNG dla każdego hosta.

---

## 3. Ścieżka Snort IDS i NIDS Nowej Generacji (`area:snort-ids`)

- [ ] **(`#20` · v3.1.0) Rozszerzenie Reguł + Zestaw PCAP Offline w CI:** profile (`strict`/`balanced`/`soc-hunt`), wykrywanie ARP/DHCP spoofing oraz w 100% automatyczna weryfikacja wyzwalania reguł na testowych plikach PCAP bez ingerencji w sieć.
- [ ] **(`#23` · v3.1.0) Dwukierunkowy Pipeline Snort ↔ Fortress XDR ↔ AdGuard:** przypisywanie każdego alertu `alert.ids` do właściwego `PID` + procesu + historii DNS przez Sysmon ID 3 oraz dołączanie werdyktu XDR do powiadomień `ntfy`.
- [ ] **(`#24` · v3.1.0) Aktualizator Reguł Społecznościowych (ET Open / Community) przez Tor:** pobieranie zweryfikowane przez SOCKS5, obowiązkowa walidacja `snort.exe -T` na kopii tymczasowej oraz automatyczny rollback w przypadku anomalii.
- [ ] **(`#21` · v4.0.0) Migracja/Współistnienie ze Snort 3 (Win64 Npcap):** silnik wielowątkowy, nowoczesne inspektory DNS/TLS, skrypty Lua i bezpośredni eksport `alert_json` do XDR.
- [ ] **(`#22` · v4.0.0) Suricata 7/8 (Linux / Gateway / Hyper-V) z Natywnym JA4 i EVE JSON → XDR:** przechwytywanie `AF_PACKET`, `ja4-fingerprints: yes`, reguły TLS bez SNI oraz konektor `xdr_suricata_eve.py`.

---

## 4. Ścieżka Jądra, Antyforensyki i Maksymalnej Kompartmentalizacji (`area:kernel-hardening`)

- [ ] **(`#25` · v4.0.0) Natywny Killswitch w Jądrze Windows Filtering Platform (WFP `default-deny`):** odwracalna podwarstwa zezwalająca wyłącznie na loopback `:53`/`:18443`, `tor.exe`/`unbound.exe` oraz podpisaną białą listę procesów.
- [ ] **(`#27` · v4.0.0) Anonimowy Czas (NTS / `sdwdate` przez Tor), Pasywne NCSI i Antyforensyka:** eliminacja jawnego NTP (`time.windows.com`) i sond NCSI, wyłączenie `hiberfil.sys`, aktywacja `ClearPageFileAtShutdown` oraz audyt losowania adresów MAC Wi-Fi.
- [ ] **(`#26` · v5.0.0) Silnik Tor w języku Rust (`Arti` 2.x) + Natywne `Vanguards` + Szyfrowanie CGO:** bezpieczny pamięciowo backend `-TorEngine arti` z natywną ochroną przed odkrywaniem węzłów Entry Guard.
- [ ] **(`#28` · v5.0.0) Odizolowana Brama Hyper-V w Stylu Whonix + Profil Amnezyjny RAM-Only:** odseparowana mikro-VM bramy bez bezpośredniej ścieżki fizycznej z Windows oraz szyfrowany wolumen RAM z zerowym zapisem na SSD/NVMe.

---

## 5. Ścieżka Supply Chain, Najmniejszych Uprawnień i Obserwowalności (`area:supply-chain`, `area:observability`)

- [ ] **(`#32` · v3.1.0) Lokalny Web Dashboard Zero-Telemetry (`127.0.0.1`) + Prometheus + `fortress-status.ps1`:** zunifikowana konsola wizualna uwierzytelniana tokenem Bearer (opóźnienia DNS/Tor, ONNX/LLM/VRAM, graf Kill-Chain i alerty Snort) z 0 połączeń zewnętrznych.
- [ ] **(`#29` · v4.5.0) Konta Wirtualne `NT SERVICE`, Skrypty `AllSigned` (TPM/DPAPI) i Manifest HMAC-SHA256:** usunięcie `-ExecutionPolicy Bypass` z zaplanowanych zadań oraz zabezpieczenie manifestu przed złośliwym przeliczeniem.
- [ ] **(`#30` · v4.5.0) Weryfikacja GPG Tor + Node SHASUMS + SBOM CycloneDX + Powtarzalne Kompilacje + OpenSSF Scorecard ≥ 9.0:** deterministyczne pakowanie bit-do-bitu z atestacją SLSA i dołączonym SBOM w każdym wydaniu.
- [ ] **(`#31` · v4.5.0) Ciągły Fuzzing (DNS / SOCKS5 / XDR API) i CI End-to-End w Windows Sandbox (`.wsb`):** ponad 10 000 zniekształconych pakietów oraz czysty cykl instalacja → weryfikacja → deinstalacja.
- [ ] **(`#33` · v4.5.0) Natywna Zgodność Linux (`systemd` Hardened + eBPF/LSM) i Brama OpenWrt/VLAN:** przezroczyste przechwytywanie `DNAT :53` dla poszczególnych sieci VLAN (Główna, Goście, IoT/Smart TV) oraz izolacja przez `cgroup`/`UID`.

---

## Decyzje Odrzucone lub Ograniczone Projektowo

- **Ślepa globalna blokada QUIC `443/UDP`:** psuje legalny ruch HTTP/3 i wideorozmowy; blokowany jest wyłącznie ruch `443/UDP` do znanych publicznych IP DoH oraz `853/UDP` (DoQ), pozostawiając granularną kontrolę per proces dla WFP (`#25`).
- **Komercyjny podwójny VPN nad Torem bez kompartmentalizacji:** wprowadza scentralizowaną stronę trzecią i dodatkowe opóźnienia bez przewagi nad 3-skokowym obwodem Tor + Sharding/ODoH.
- **Manipulacja podpisanymi bibliotekami DLL Windows (`ServiceDll` / `ipnathlp.dll.disabled`):** odrzucona na stałe ze względu na bezpieczeństwo i stabilność po Windows Update.
