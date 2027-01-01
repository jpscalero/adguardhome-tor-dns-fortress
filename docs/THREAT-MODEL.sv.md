# 🔐 Hotmodell och STRIDE / LINDDUN-matris (v3.0.0)

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Skyddade Kritiska Tillgångar

| Tillgång | Plats | Tillämpat skydd | Konsekvens vid kompromettering |
| :--- | :--- | :--- | :--- |
| **Inloggning till AdGuard-panelen** | `C:\AdGuardHome\config\.env` | Windows-kryptering **DPAPI `LocalMachine`** + ACL för `SYSTEM`/`Administrators` utan `Users`/AppContainer | Full kontroll över filtrering och DNS-upstreams |
| **Fortress XDR API Bearer-token** | `C:\FortressXDR\config\api.token` | 256-bitars CSPRNG, endast `127.0.0.1:18443`, tidskonstant jämförelse (`hmac.compare_digest`) | Lokal åtkomst till telemetri eller injektion av falska frågor |
| **HMAC-salter (DNS Guard och XDR)** | `data/ai_salt.txt`, `C:\FortressXDR\config\hmac.salt` | 256-bitars efemära/lokala; ingen domän i klartext sparas i cache/incidenter | Ordlistebaserad återskapning av hashade domäner |
| **ONNX- och GGUF-modeller (XDR)** | `C:\FortressXDR\models\` | Obligatoriskt fail-closed SHA-256-manifest (`xdr_integrity.py`) | Förgiftning av bedömningar eller skadlig kodexekvering |
| **Hemligt Snort `ntfy`-topic** | `C:\Snort\etc\notify.env` | DPAPI `LocalMachine` + omfångsbaserad ACL (`SYSTEM`, `Administrators`, `S-1-5-19:R`) | Obehörig mottagning av IDS-larmmetadata |
| **Querylog och livestatus** | RAM (`AdGuardHome`), `data/` | `querylog` 1 timme i RAM, `statistics` 24 timmar, begränsad ACL på `data/` och `logs/` | Profilering av surfvanor |
| **Nätverksidentitet (publik IP)** | Utanför värden | 3-hopps Tor-tunnel + `IsolateSOCKSAuth` + blockering av direkt DoT/DoQ/DoH | Direkt identitetskorrelation av ISP eller DNS-resolver |

---

## Angriparprofiler och Faktiska Motåtgärder

| Angripare | Kapaciteter | Aktiva försvar i v3.0.0 |
| :--- | :--- | :--- |
| **ISP med DPI / Censur** | Inspektion av DNS `:53`, SNI/IP-blockering, NXDOMAIN-kapning | DoH över Tor (`5336 -> 9050`), *EDNS0 Padding* 128 B, DNSSEC, GoodbyeDPI samt `obfs4`/`snowflake`-bryggor (`tor-bridges.ps1`) |
| **Tredjeparts DNS-resolver** | Loggning och profilering av DNS-frågor | Profil `tor` utan användarens IP (kretsrotation); profil `privacy` med **rekursiv Unbound** utan tredje part |
| **Oprivilegierad lokal skadlig kod** | Filläsning, DNS-bypass till direkt IP, DGA, beaconing, RWX-injektion | ACL:er utan `Users`/`S-1-5-21-...`, WFP-blockering av `:53`/`:853`/DoH-IP, AI DNS Sentinel (18 signaler), Fortress XDR (4 ONNX + Sysmon + DNS Bypass + JA4 + Memscan) och Snort (76 regler) |
| **Angripare på lokalt nätverk (LAN)** | Nmap-skanning, SSH/RDP/SMB brute force, WinRM/WMI, WPAD, LLMNR/NBT-NS | LLMNR/NetBIOS/WPAD/SMBv1 inaktiverade, inkommande brandvägg på interna portar samt Snort IDS med 76 regler och larm via Tor |
| **Prompt Injection via domäner/loggar** | Manipulerade DNS-namn, `cmdline` eller User-Agents för att vilseleda 8B LLM | Strikt isolering med `<<< >>>` i `xdr_llm_orchestrator.py`, tvingande JSON-schema, konsensus med **Djävulens advokat** och `DRY_RUN=1` som standard |
| **Skadlig kod med Administratörsrättigheter** | Modifiering av skript, stopp av tjänster eller regler | Återhämtning med `sc failure`, Watchdog + Väktare + Analysator, SHA-256 + Authenticode-manifest. **Inte osårbar** (se [LIMITS.sv.md](LIMITS.sv.md) och Roadmap v4.0–v5.0) |

---

## Sammanfattad STRIDE / LINDDUN-matris

| Kategori | Konkret hot | Implementerad motåtgärd | Verifiering |
| :--- | :--- | :--- | :--- |
| **Spoofing** | DNS/WPAD/LLMNR-kapning i LAN eller förfalskning av DNS-svar | DNSSEC, `harden-network-protocols.ps1`, Snort `1000060`–`1000072` | `test_fortress.ps1` (#6, #22, #29) |
| **Tampering** | Manipulation av `.ps1`-skript, ONNX/GGUF-modeller eller `AdGuardHome.exe` | ACL:er utan `Users` och kvarvarande SID:er, `integrity-check.ps1` (SHA-256 + Authenticode), `xdr_integrity.py` | `integrity-check -Verify`, `test_v45.py` |
| **Repudiation** | Tyst radering av loggar eller stopp av sensorer | Sysmon + Security ID `1102`, `watchdog-guard.ps1`, `analyzer-events.jsonl`, roterad `alert.ids` | `test_fortress.ps1` (#13, #19, #29) |
| **Information Disclosure / Linkability** | Läcka av DNS-frågor, `.onion`, CLI-hemligheter eller riktig IP till `ntfy` | Fail-closed failsafe, DPAPI, efemära filer utan CLI-hemligheter, fail-closed `snort-notify.ps1` via Tor, saltade HMAC-hashvärden | `guard.test.js`, `test:ai`, `gitleaks` |
| **Denial of Service** | Port 53-kapning (`SharedAccess`), fallande Tor-kretsar eller VRAM-läcka | `IcsDnsEnabled=0`, stegvis Watchdog v3.1, begränsad nedkylning i `doh-tor-bridge.js`, städning av kvarlämnade `llama-server.exe` | `guard.test.js` (#131–#140), `test_v45.py` |
| **Elevation of Privilege** | Skrivning i skript som körs av uppgifter under `SYSTEM` eller `LOCAL SERVICE` | `Assert-SnortScriptNotUserWritable`, rensning av kvarvarande ACE:er i `Grant-Acl` och `Set-FortressPathAcl`, `ControlPort` med `CookieAuthentication 1` | `npm run test:admin` (3/3), `test_fortress.ps1` (#20, #28) |

---

## Projektets Egen Attackyta

1. **Schemalagda uppgifter under `SYSTEM`:** kräver absolut integritet för installationsmappen; lindras genom skyddade ACL:er utan arv, rensning av oprivilegierade SID:er samt vidareutveckling mot `AllSigned` + `NT SERVICE`-konton (Issue `#29`).
2. **Loopback-portar (`53`, `3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`):** endast åtkomliga från `127.0.0.1` och blockerade i inkommande brandvägg; XDR-API (`18443`) kräver 256-bitars Bearer-token och `ControlPort` (`9051`) kräver cookie.
3. **Beroende av externa binärer:** `descargar-componentes.ps1` låser SHA-256-hashvärden och validerar Authenticode; `fortress-xdr` kontrollerar SHA-256 för varje `.onnx`- och `.gguf`-modell före inferens.

---

## Antaganden och Utanför Omfattningen

- **Antaganden:** datorn är inte komprometterad i kärna/UEFI vid installation, administratörskontot tillhör uteslutande ägaren och systemklockan är tillförlitlig för DNSSEC/TLS.
- **Utanför omfattningen i v3.0.0:** anonymitet gentemot webbplatser där användaren loggar in personligen, en global motståndare med total ände-till-ände-korrelation över hela Tor-nätverket, eller skadlig kod med kärnprivilegier (adresseras delvis i Roadmap v4.0 WFP och v5.0 Hyper-V Whonix; se [LIMITS.sv.md](LIMITS.sv.md)).
