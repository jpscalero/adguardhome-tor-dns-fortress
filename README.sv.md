# 🛡️ AdGuard Home + Tor DNS Privacy Fortress

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **börjar med:** om du första gången använder [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): Ladda ner AdGuard Home, Tor och GoodbyeDPI med SHA-256-kontroll, skapa din Panelanvändare utan att visa lösenord i kommandoraden och tillämpa fästningen i ett enda steg. Guide: [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.sv.md).

> **Nuvarande version: 2.2.10**revisionsavslutning: fixa `asistente-adguard.ps1` (Panellösenordet skrevs tomt på `PANEL-CREDENCIALES.txt` Nu är det klart från minnet efter en `icacls` verifierad), giltig ACL för tidsfilen `.curlcfg` av `snort-notify.ps1` med faktiska ASI (`S-1-5-32-544` och `S-1-5-18` / `S-1-5-19`) och utesluter `node_modules` / `dist` in i `lint:ps` PSSA lägger till interaktiv paus `test_fortress.ps1` Harden. `check-i18n.py` och fullständigt översätta dokumentationen och Wiki till**12 språk**. Upprätthåller 2.2.9 (notify failed, installer SHA-256/ Authenticode Tolerans, 56 regler och mutex Snort).

> [!IMPORTANT]
> **Två oberoende utgåvor.**DNS (AdGuard Home + Tor + Unbound + GoodbyeDPI) publiceras i detta förvar.**Snort ids**har eget förvar och frisläppande: [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress). Snort driver**endast**(autonom, utan AdGuard / Tor / GoodbyeDPI) eller**med Fästningen** (gemensamt med ntfy via Tor). läget är automatiskt upptäckt. Här är Snort fortfarande integrerad med `INSTALAR-TODO.cmd` och med frisläppandet av Fortaleza DNS.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Maximal Privacy and Anti-Censorship Architecture för Windows 11/10:**
> Lokal DNS-server **AdGuard Home**Ultra-pansrad, 100% kanaliserad genom**Tor SOCKS5**med evasion**GoodbyeDPI**, sentinel**A i realtid**,**havsvatten**och**autoreparabel klocka hund**.

> [!TIP]
> 🔰 **har du aldrig använt GitHub eller PowerShell?**
>
> Följ **[Easy Installation Guide för nybörjare](docs/INSTALACION-FACIL.sv.md)**.
> Ladda ner ZIP, unbuy dem var som helst och dubbelklicka
> `INSTALAR-TODO.cmd`. Ladda ner AdGuard Home, Tor och GoodbyeDPI, skapa din användare
> från panelen och lämna allt som fungerar. Snorts valfria. Inget behov att veta
> program.

---

## 🏛️ Arkitekturdiagram

> 📖 *För detaljerad hotmodell och formell säkerhetsdesign, kolla med [docs/ARCHITECTURE.md](docs/ARCHITECTURE.sv.md) och [Wiki Officiell](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos).*

```mermaid
flowchart TD
    subgraph Host ["💻 Lokal värd (Windows 11)"]
        Browser["🌐 Webbläsare (Brave / Chrome / Firefox)"]
        Decoy["🎲 Lockbetes-DNS-brus (decoy_dns.js)"]
        Apps["📦 Systemapplikationer"]

        Browser -->|UDP/TCP-begäran 0 ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Jitter för lockbetestrafik 20-55 s| AGH
        Apps -->|UDP/TCP-begäran 0 ms| AGH

        subgraph LocalDefense ["🧠 Lokala försvarsmoduler"]
            Centinela["🤖 AI-väktare (ai_dns_guard.js)<br/>• Shannon DGA-entropi<br/>• C2-beacon-detektering<br/>• NXDOMAIN-regelinjektion"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Nmap-, SSH-, RDP-skanningar<br/>• DNS/DoT-läckor, WPAD, mDNS"]
            Watchdog["🐕 Självläkande watchdog (watchdog.ps1)<br/>• Tjänsteövervakning (Tor, AGH, GDPI, SnortIDS)<br/>• Port 53-arbitrage"]
            Cache["⚡ Optimistisk RAM-cache<br/>• 32 MB RAM (~100k poster)<br/>• Optimistisk TTL 1 min - 24 h"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Övervakar och reparerar automatiskt| AGH
        Watchdog -.->|Övervakar och reparerar automatiskt| TorProxy
        Watchdog -.->|Övervakar och reparerar automatiskt| GDPI
        Watchdog -.->|Övervakar och reparerar automatiskt| Snort
        Snort -->|DPAPI-larm via SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Anti-inspektionslager (kärnrymd)"]
        GDPI["⚡ GoodbyeDPI (WinDivert64.sys)<br/>• TCP-segmentering av SNI-paket<br/>• Falsk Host-rubrik<br/>• SNI-obfuskering"]
    end

    subgraph AnonymityLayer ["🧅 Anonymiseringslager (Tor-nätverket)"]
        DoHBridge["🔌 DoH/Tor-brygga (127.0.0.1:5336)"]
        TorProxy["🧅 Tor SOCKS5-gateway (127.0.0.1:9050)"]
        OnionDNS["🧅 Inbyggd Tor DNS-resolver (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Externt nätverk (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 primär + Cloudflare-reserv via Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare)<br/>• EDNS0 Padding + validerad DNSSEC"]
        OnionNet["🧅 Tor-nätverket (.onion-dolda tjänster)"]
    end

    AGH -->|DNS-loopback 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|.onion-frågor| OnionDNS
    TorProxy -->|Krypterad 3-hops-tunnel| Resolvers
    OnionDNS --> OnionNet
```

---

## ✨ Huvudfunktioner

| Modul | Funktion och nytta |
| :--- | :--- |
| **🧅 Tunnel Tor SOCKS5 Integral** | AdGuard Home talar inte med Internet: Använd Tor `127.0.0.1:5350`s DNSPort (rekommenderad) eller `127.0.0.1:5336` lokal bro som en uppströms. Din IPA ser inte domänerna eller beslutsfattaren. |
| **📈 Real-time analysator** | `fortress-analyzer.ps1` kontrollerar varje minut tjänster, DNS UDP / TCP, Tor, adaptrar, anti-escape regler, CPU / RAM / skiva och direkta läckor. Reformer tjänster, DNS, brandvägg och uppströms efter två buggar Reboot AdGuard. Status vid `data/analyzer-state.json` och händelser på `data/analyzer-events.jsonl`. |
| **🌍 DoH Quad9 + Cloudfrare med Tor** | Bron använder Primary Quad9 (`9.9.9.9` / `149.112.112.112`) med Cloudflare-stöd (`1.1.1.1` / `1.0.0.1`), med ett giltigt TLS-certifikat, lägger till *EDNS0-beläggning* RFC 8467 och skickar DO-biten (konfigurerbar med `DOH_UPSTREAMS`). |
| **⚡ High Speed Optimist Caché** | 32 MB RAM för mer än 100 000 domäner. Omedelbara svar på 0 ms för återkommande domäner, uppfriskande i bakgrunden utan användar latens. |
| **🛡️ DPI (GoodbyeDPI)** | Segmentering av TCP-paket och SNI-effektivitet för att undvika statliga brandväggar, djup övervakning av IPS och censur. |
| **🛠️ infödda lösningsport 53 Windows 11** | Den innehåller ett skiljemanus som neutraliserar kapningen av `0.0.0.0:53 UDP` av `SharedAccess`-tjänsten (ICS / Hyper-V Default Switch). |
| **🤖 Sentinel AI i realtid** | Node.js script som analyserar live query log, beräknar Shannons entropi (DGA malware detection) och övervakar vanliga C2-beacons. |
| **🎲 Seat Traffic Generator (Decoy)** | Injicera statistiska buller och slumpmässiga jitterkonsultationer till neutrala och akademiska platser för att bryta profilen för surfvanor. |
| **🐕 Watchdog Rapporterbar** | En bakgrundsövervakningstjänst som övervakar statusen för Tor, AdGuard Home och GoodbyeDPI och automatiskt återinitierar dem med misslyckande. |
| **🌱 Solicitor (Unbound)** | `privacy`-profil: Lösningar från roten med lokal DNSSEC validering, utan delegat till Quad9 / Cloudflare. Ingen tredje part ser mönstret av konsultationer. |
| **🔐 anti-hantering plattan** | En lättläst ACL, automatisk återhämtning, titta på hund med upprepa var 5 min, titta på var 10 min och SHA256 tecken på skripten. |
| **🕵️ webbläsare integritet** | Firefox med ett enhetligt fingeravtryck (UTC tidszon, en-US-språk) och isolerade cookies Chrome / Edge utan tredjepartscookies eller direkt WebRTC. |
| **🔗 Local**-protokoll | Deaktiverar LLMNR, NetBIOS om TCP / IP, WPAD och SMBv1 (server och klient), stänger namnförgiftning och NTLM reläer på LAN. Reversibel med `-Undo`. |
| **🪟 Windows** Edit Profiler | Det upptäcker Home, Pro, Education eller Enterprise och tillämpar endast den här skärningen som stöder utan att bryta DNS / Tor-kärnan. |
| **🔎 Snort 2.9.x Win64 IDS (tillval)**| passiv nätverksövervakning `C:\Snort` spår Npcap samexisterar med WinDivert (`scripts/setup-snort.ps1`),**56 lokala regler** (`config/local.rules`), tryck `ntfy` tipped med Tor (`scripts/snort-notify.ps1`), konsolchef (`GESTOR_SNORT.cmd`), 1 klick (`COMPROBAR_SNORT.cmd`) och Reversion (`revert_snort.ps1`). Som ett självständigt projekt och release: [Snort Fortress](https://github.com/jpscalero/snort-fortress) (autonom och led). |

---

## 🪟 Redigera kompatibilitet för Windows och Ethernet

Installationsprogrammet upptäcker faktisk systemredigering och anpassar härdningen:

| Edit | Profil | Vad man ska lägga till i kärnan |
|---|---|---|
| **Home** | Grundläggande | Bara DNS / Tor / brandvägg / misslyckande / titta på hundkärna. |
| **Pro** | Avancerad | Brandväggsregister, DNS Customer registry, Defer audit (ASR / NP / CFA), App Control, BitLocker och Hyper-V / Sandbox vid läsning. |
| **Utbildning** | Utbildning | Allt om Pro plus AppLocker, Creative Guard och Application Guard i läsning. |
| **Enterprise** | Företag | Allt om utbildning och `edition-hardening.report.json` Consolidated Report. |

Den faktiska upplagan kommandon: En hemdator kan inte köra Pro-moduler,
Utbildning eller företag och pro kan inte köra utbildning / företag, eller
även tvinga `-Edition` för hand (profilnedskärningar och varningar).

**Arbetar du för Ethernet och WiFi?** Ja. Installations- och Failsecure fix
IPv4 `127.0.0.1` för alla icke-loopback-adaptrar med IP, inklusive WiFi,
virtuellt och oanslutet. IPv6 `::1` gäller även när IPv6-högen är
auktoriserat på detta lag är inaktiverat av politik
(`DisabledComponents=255`), så det finns ingen IPv6-adress för att konfigurera och ingen
Detta protokoll har läckt. Brandväggen blockerar per port (inte som gränssnitt) och
AdGuard / Tor lyssnar på loopback. Kontrollera särskilda fall
som VPN som inför dina DNS, IPv6-bara nätverk eller fångna portaler. Matrisen
fullständiga, kontrollera kommandon och dessa fall är i
**[docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.sv.md)** och DNS förändring
IPv4 / IPv6 på **[docs/DNS-ALL-INTERFACES-2026-11-28.md](docs/DNS-ALL-INTERFACES-2026-11-28.sv.md)**.

---

## 🚀 Snabb användning (1-klick)

> 🔰 **är detta första gången?**Använd**[Easy Installation Guide](docs/INSTALACION-FACIL.sv.md)**.
> Ladda ner ZIP, unbuy dem var som helst och dubbelklicka
> `INSTALAR-TODO.cmd`. Installationsprogrammet laddar ner AdGuard Home, Tor och GoodbyeDPI,
> Skapa din Panelanvändare och lämna allt som fungerar. Snorts valfria.

### Installation på ett steg (rekommenderas, Windows)

1. Ladda ner förvaret med **Code → Ladda ner ZIP** och unbuy det.
2. Dubbelklicka på `INSTALAR-TODO.cmd` och acceptera Windows meddelande.
3. Vänta. I slutet kommer du att se Panel, `admin`-användare och filväg
med lösenordet (`C:\AdGuardHome\PANEL-CREDENCIALES.txt`).

Installationsprogrammet hämtas från hans officiella sidor, slutför hans
AdGuard Home assistent för API (utan webbläsare) och fråga om du vill ha Snort.
Lösenordet skrivs aldrig i installationsloggarna.

### Manuell installation (avancerad)

1. Installera AdGuard Home på `C:\AdGuardHome` och skapa din användare som assistent.
2. Unzip Tor på `C:\Tor` och, valfritt, GoodbyeDPI på `C:\GoodbyeDPI`.
3. Dubbelklicka på `INSTALAR.cmd` och följ instruktionerna.

För att kontrollera status när som helst, dubbelklicka på `COMPROBAR.cmd`.
För att ångra förändringar, dubbelklicka på `DESINSTALAR.cmd`.

### Krav
1. **Windows 11 eller 10 (64-bitars)** med PowerShell 5.1 eller PowerShell 7 +.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) installerad eller avvecklad på `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) installerad som tjänst (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) installerad som tjänst (`service_install_russia_blacklist.cmd` eller liknande).
5. [Node.js](https://nodejs.org/) (valfritt men rekommenderat för AI Sentinel och Fancy Traffic).

### Automatiserad installation

> **På en ny**-dator, använd `INSTALAR.cmd` (eller enkel guide): Denna installatör
> avancerade förutsätter att AdGuard Home redan har en administratör skapad på sin
> Assistent och genererar inte lösenordshash själv.

Öppna en PowerShell-konsol som **Administrator** och kör:

```powershell
# Clonar o descargar el repositorio
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Ejecutar el instalador automatizado
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Installationsprogrammet:
* Neutraliserar port 53 kapning på Windows 11.
* Tilldela AdGuard Home uteslutande till `127.0.0.1:53` (och `::1:53` om IPv6 är aktiverat).
* Kopiera `AdGuardHome.template.yaml`-skärmad konfigurationsmall om ingen tidigare konfiguration existerar.
* Konfigurera alla icke-loopback-adaptrar med IP till `127.0.0.1` lägg till `::1` endast om IPv6-högen aktiveras.
* Detekterar Windows Home / Pro / Utbildning / Företag och tillämpa den härdning som tillåter varje problem.
* Applicera den valda DNS-profilen (`-Profile tor|speed|censorship|privacy`) `tor` söker DoH / Tor bridge och `privacy` distribuerar återkommande Unbound.
* Ena webbläsarens fingeravtryck och isolera cookies (`harden-browser-privacy.ps1`).
* Fits LLMNR, NetBIOS på TCP / IP, WPAD och SMBv1 (`harden-network-protocols.ps1`).
* Blinda-skript, tjänster och anti-handlingsuppgifter (`protect-fortress.ps1`).
* Han söker vakthunden med en upprepning var 5: e minut, hans analysator varje minut och hans vårdnadshavare var 10: e minut.
* Den kör 28 kontrollövervakningspaket (och integrerar eventuellt Snort-ID med `-IncludeSnort` eller `scripts\setup-snort.ps1`).

Egen återkommande profil (valfri, rekommenderad för maximal integritet):

```powershell
# El ZIP oficial de Unbound se descarga aparte y se verifica su SHA256
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Volver al perfil DoH sobre Tor (puente local 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

Installationsprogrammet accepterar också `-Profile tor|speed|privacy|censorship` om du väljer
`privacy` utan Unbound, meddela och använda `tor`.

---

## 🧪 Övervakning och diagnos

Kontrollera när som helst att fästningen fungerar till 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Förväntad produktion:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Avanzado
   Hardening de edicion: 7 modulo(s), 0 aviso(s)

[1] Puerto 53 UDP vinculado exclusivamente a AdGuard Home... OK
[2] Túnel Tor SOCKS5 en escucha y salida anónima (127.0.0.1:9050)... OK
[3] Puerto DNS nativo de Tor en escucha (UDP 127.0.0.1:5350)... OK
[4] Resolución DNS local en 127.0.0.1:53 (github.com)... (159ms) OK
[5] Resolución nativa de dominios Tor .onion (Virtual IP 10.x.x.x)... OK
[6] Bloqueo activo de telemetría y dominios de riesgo (NXDOMAIN)... OK
[7] Servicio GoodbyeDPI (Anti-DPI / WinDivert)... OK
[8] Centinela AI de detección DGA/C2 (ai_dns_guard.js)... OK
[9] Generador de tráfico señuelo anti-fingerprinting (decoy_dns.js)... OK
[10] Neutralización de secuestro de puerto 53 (SharedAccess/ICS)... OK
[11] Permisos de config\.env restringidos (sin Usuarios/AppContainer)... OK
[12] Reglas anti-fuga DoT 853 y mDNS 5353 activas... OK
[13] Heartbeat del watchdog reciente (< 120 s)... OK
[14] Tarea programada del failsafe registrada... OK
[15] DoH del navegador desactivado por politica (Chrome/Edge)... OK
[16] Integridad del binario de AdGuardHome (hash registrado)... OK
[17] DNS real de Windows apunta a la fortaleza en IPv4 (IPv6 ::1 si está habilitado)... OK
[18] Perfil DNS activo (puente DoH/Tor o Unbound)... OK
[19] Watchdog con repeticion y guardian anti-manipulacion registrados... OK
[20] Directorio protegido y servicios con recuperacion automatica... OK
[21] Integridad de scripts y puertos sensibles cerrados al exterior... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 desactivados (red local)... OK
[23] Upstream DNS seguro y AdGuard sin conexiones DNS directas... OK
[24] Perfil privacy sin resolutor de terceros en la ruta... OK
[25] Alertas externas opt-in (ntfy/Telegram) sin datos de consultas... OK
[26] Tor con salida directa o puentes obfs4/snowflake... OK
[27] Rotacion de upstreams verificada sin deriva... OK
[28] Endurecimiento v2.2 (ControlPort con auth, DoQ 853/UDP, IPs DoH)... OK

==========================================================
   ✅ TODAS LAS PRUEBAS SUPERADAS (29/29): FORTALEZA 100% ACTIVA
==========================================================
```

För att också kontrollera **Snort IDS** vid 1 klick: dubbelklicka på `COMPROBAR_SNORT.cmd` (eller `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

För att hantera Snort med en guidad meny (status, varningar, regler, konfiguration, verifiering, service, rotation, meddelanden, integritet, rapport och uppgifter): dubbelklicka på `GESTOR_SNORT.cmd` (eller `powershell -ExecutionPolicy Bypass -File snort-manager.ps1 -Opcion 1`).

För att självständigt verifiera (utan att förlita sig endast på sina egna skript) att det inte finns några läckor, simulerade block eller vilseleda cache - negativa tester mot `8.8.8.8` / `853`, DNSSEC brutna `dnssec-failed.org`, faktisk IP-produktion Tor, `alert.ids` live och SHA-256 integritet -, kolla [docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.sv.md).

---

## 📈 Realtidsanalysator

Installationsprogrammet registrerar `AdGuardHome_Fortress_Analyzer`, som kör en cykel
Varje minut. Analysatorn kontrollerar tjänsterna `AdGuardHome`, `tor` och
`GoodbyeDPI`, faktiska DNS av UDP och TCP, DNSPort 5350, bridge 5336 endast
Om YAML använder dem, adaptrar, anti-läcka regler, Heartbeat, CPU,
RAM och disc. Om något misslyckas, starta tjänster, applicera `127.0.0.1`
Återaktiverar regler och, om den inställda bron inte svarar, ändrar 5350
Uppströms till `127.0.0.1:5350`. Efter två DNS-fel startar AdGuard med
kylning.

```powershell
# Una pasada manual (la tarea ya lo hace cada minuto)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Estado, eventos y log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Varningarna registreras på `data/analyzer-events.jsonl` och `analyzer.log`.
valfritt (opt-in) kan du slå på varningar utanför av `ntfy` eller Telegram.
Detaljer och gränser på [docs/ANALYZER.md](docs/ANALYZER.sv.md).

## 🔎 Nyheter från 2.2.4 - installation i ett steg för nybörjare

- **`INSTALAR-TODO.cmd` (`scripts/instalar-todo.ps1`)**: en dubbelklick nedladdning AdGuard Home, Tor Expert Bundle och GoodbyeDPI från sina officiella sidor, komplett AdGuard Home API Wizard, tillämpa fästningen, installera tjänsterna och kontrollera resultatet. Snorts valfria och hon undrar i slutet.
- **Automatic Downloads and Credentials (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: Ladda ner och ta bort komponenterna från en idempowerful form (`-SoloLista`, `-Force`) och skapa användaren och lösenordet för Panelen av `/control/install/configure`, utan en webbläsare.
- **lösenord utanför** loggar: `instalar-todo.log` innehåller inte längre Panelens lösenord. Den lagras endast på `C:\AdGuardHome\PANEL-CREDENCIALES.txt` och `config\.env`.
- **`LEEME-PRIMERO.txt`** med 4 installationssteg inuti paketet.

## 🔎 Nyheter från 2.2.8 - `test_fortress.ps1` utan administratör

- **Test autoelevation (`scripts/test_fortress.ps1`)**: Om det inte körs som administratör, frisätts det till ett förhöjd fönster med UAC (`-NoExit` för att bevara resultatet) och slutar med kod 1. Om UAC annulleras, förklara hur man kör det (`COMPROBAR.cmd` eller PowerShell som administratör).
- **Utan falskt**-tillstånd: Tidigare provocerade `C:\AdGuardHome`s ACL "Rejected Access" vid kontrollerna 14, 16, 20, 21 och 23 (21 / 28) även om utrustningen var korrekt. Kontrollera 16 använder `$env:FORTRESS_DIR` (som standard `C:\AdGuardHome`) och `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`.
- **Check**: `test_fortress.ps1` 28 / 28 i hög, `integrity-check.ps1 -Verify` 49 oförändrade filer och regenererade manifold (`-Create`). Detalj i `CHANGELOG.md` och `AUDITORIA.md` H8.

## 🔎 Nyheter från 2.2.7 - Starkare Snort och komplett chef

-  **56 lokala regler (`config/local.rules`, `extras/snort/local.rules`)** Från: 23 nya regler (`SID 1000090` – `1000112`) mot SSH / RDP bruttokraft, ICMP-skannrar och översvämning, avlägsen från utanför LAN, Telnet / FTP / SMB / RDP / VNC / SSDP till Internet, bakdörr / C2-portar (`1337, 4444, 4445, 6667, 31337` hög ICMP-exfiltration, användaragenter (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) och nedladdningar `.exe` / `.ps1` / `.bat` av HTTP.
- **mindre fejkade positiva**: `HOME_NET` inkluderar lokal multicast `224.0.0.0/4` LAN SSDP / UPnP (`239.255.255.250:1900`) slutar markera `1000100`. Alla nya DII har `event_filter` med ursprung (60 eller 120 s).
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: konsolprogram med 12 alternativ (status, varningar, regler och sökningar av SID, konfiguration, verifiering, service, rotation, ntfy-meddelanden, integritet, fullständig rapport, uppgifter och detaljerad hjälp) och `-Opcion N` direktläge för automatisering.
- **varmt kontrollerat**: `snort -T` med 56 regler, faktisk skjutning av `1000090`, `1000101`, `1000105` och `1000110`, testad chef och `verify_snort.ps1` 28 / 28.

## 🔎 Nyheter från 2.2.3 - Snort 2.9.x Win64 IDS infödda

- **Automated (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: Snort 2.9.x konfigurerar Win64 i passivt läge på den fysiska LAN-adaptern via**Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), som samexisterar med `WinDivert` (GoodbyeDPI) utan att störa porten `53`.
- **27 lokala regler (`SID 1000001` – `1000081`)**: De upptäcker övervakade domäner, CRI-pings på LAN, Nmap-skanningar (SYN / FIN / XMas / NULL / Payload), SSH (`:22`) och RDP (`:3389`), DNS / DoT utanför AdGuard / Tor-trafik mDNS / LLMNR / NBT-NS och attackerar WPAD.
- **ihållande tjänst, tryck DPAPI / Tor och rotation (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: NSSM `SnortIDS` service, automatisk övervakning på Watchdog, `alert.ids` rotation och `ntfy` information med DPAPI chiffer via Tor SOCKS5 (`127.0.0.1:9050`) med *räntebegränsning* och intern IP sanitet.
- **1-klickskontroll och tydlig version**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) och `revert_snort.ps1`. En komplett guide till [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.sv.md).

```powershell
# Simular e instalar Snort IDS integrado con The Fortress (Administrador)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Comprobar Snort + The Fortress o revertir solo Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ Nya 2.2.0 - Kryptografiska och Supply Chain

- **Bridge DoH / Tor utan tryck + *EDNS0 beläggning* (`scripts/doh-tor-bridge.js`)**: tar bort den unika `User-Agent`, fyller DNS-paket med 128 byte (RFC 8467) och roterar SOCKS5-kretsar var 10: e minut med `IsolateSOCKSAuth`.
- **Control `9051` autentiserad (`CookieAuthentication 1`)**: blockera lokala icke-privilegierade frågor till Tor medan `watchdog.ps1` och `tor-bridges.ps1` automatiskt autentiseras med cookie / lösenord.
- **Anti-bypass DoQ (`853/UDP`) och offentliga DoH (`443`)**: koordinerade regler på Windows Firewall och `nftables` (och tillfälligt inaktiverad av `failsafe-dns.ps1` i nödsituationer).
- **`.env` Secrets med Windows DPAPI (`scripts/protect-env-secrets.ps1`)** och `ai_dns_guard.js` till Gemini-konsultationer som dirigeras av Tor SOCKS5 (`AI_USE_TOR=1`, *misslyckades med att stänga*).
- **Integrity Authenticode + CI /**bepansrade release: signering validering vid kritiska binärer, åtgärder som fastställts av oföränderliga SHA,**CodeQL**JS och**SLSA Provenance** i utgåvor.

```powershell
# Ver estado o cifrar secretos de config\.env con Windows DPAPI (como Administrador)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ Nyheter från 2.1.0 - Nätverk och Tor Loading

- **Puente Tor assisterad `scripts/tor-bridges.ps1`**: Detekterar Tor block
`ControlPort 9051` (medveten migration med `-EnsureControl`) eller fel
och tillämpa `snowflake` eller `obfs4` efter validering
`tor.exe --verify-config` och `.bak-bridges-*` kopior. Reversibel med `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** verifierad: Testa test
resolution och DNSSEC (bit) `AD`) `127.0.0.1:5336`, `127.0.0.1:5350` och
`127.0.0.1:5335` innan du ändrar efterfrågan `UPSTREAM_ROTATION=1` på
`config/.env` (daglig uppgift `AdGuardHome_Fortress_UpstreamRotate` vid 04: 00),
Giltig oförändrad YAML + `--check-config` och återställs automatiskt om Failed
efter port 53 check.
- **Exteriör opt-in (`scripts/fortress-alerts.ps1`)**: Meddela om `ntfy`
(`https://` eller `http://127.0.0.1`/`localhost`) eller Telegram (TLS 1.2 +) om
pipeline går ner eller Failsafe går i nöd. Skicka bara utrustning, nivå,
kod, ange meddelande och tid UTC (aldrig domäner eller förfrågningar) med en
`ALERT_MIN_INTERVAL` frekvens.
- **Anti-Linux läcka med `nftables` (`scripts/linux/nftables-fortress.sh`)**:
`inet fortress` med Tor Numeric UID (`--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` och `--status`.

Valfria nycklar som läggs till i `config/.env` (migreras automatiskt genom
installatör utan att skriva över befintliga värden): `UPSTREAM_ROTATION`,
`UPSTREAM_CANDIDATES`, `ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`,
`TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` och `ALERT_MIN_INTERVAL`.

```powershell
# Diagnóstico de puentes Tor y validación del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Verificación / simulación de rotación de upstreams (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Estado de alertas externas opt-in
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ Kända risker och operativa gränser

Innan du använder fästningen i produktionsmiljöer eller dagliga spelstationer har du följande tekniska aspekter:

1. **Påverkan av GoodbyeDPI / WinDivert på Anticheats och EDRs**:
   - GoodbyeDPI använder [WinDivert](https://reqrypt.org/windivert.html) kernel-nivå paketfiltrering förare.
   - Vissa moderna videospel anti-trap system (t.ex. *Vandard*, *Easy Anti-Cheat*, *BattlEye*) eller företags EDR-lösningar kan upptäcka närvaro eller injektion av WinDivert-paket som en onormal aktivitet eller krokkonflikt. Om du upplever oförenligheter kan du pausa eller avinstallera GoodbyeDPI-tjänsten utan att påverka den lokala DNS-upplösningen av Tor.
2. **Initial DNS Resolution Latency av Tor**:
   - DNS-konsultationer som passerar genom de tre stegen i Tor-nätverket upplever en typisk latens mellan **200 ms och 800 ms** vid första konsultationen (cache miss).
   - Men med **Caché Optimist på RAM**(32 MB / 100.000 + loggar), efter vanliga domänkonsultationer löses omedelbart på**0 ms**, uppfriskande i bakgrunden utan att straffa användarens surfupplevelse.
3. **High Risk TLDS (`.zip`, `.mov`, etc.)** förebyggande blockad:
   - Standardkonfigurationen blockerar domäner som använder TLDS ofta associerade med fying- och filtilläggsförklarande kampanjer (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream`Om du måste ha tillgång till någon legitim företagswebbplats under dessa TLD, kan du lägga till en undantagsregel för att `Filtros -> Reglas personalizadas` på AdGuard Home ej: `@@||ejemplo.zip^`).
4. **University och företagsnätverk, fångna portaler och VPN**:
   - På campus eller företag ser Failsecure den lokala hamnen `127.0.0.1:53` levande och håller en utanför `53`-port låst medan en *Split-DNS* eller en *Kill-Switch* med WFP och med `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Se detaljerad diagnos och hur man lever eller pausar med [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.sv.md#använd-på-universitet-arbetsplatser-och-med-vpn) rent.

---

## 📁 Repository struktur

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Configuración maestra blindada de AdGuard Home
│   ├── torrc.template                # Configuración endurecida del servicio Tor
│   ├── unbound.conf.template         # Resolutor recursivo: solo loopback + DNSSEC
│   ├── snort.conf.template           # Plantilla pasiva Snort 2.9.x Win64 (checksum_mode: none)
│   ├── local.rules                   # 56 reglas locales IDS (fuerza bruta, escaneos, fugas DNS, WPAD, descargas)
│   └── .env.example                 # Variables de entorno y credenciales de ejemplo
├── scripts/
│   ├── install_fortress.ps1         # Instalador automatizado para Windows 11/10
│   ├── test_fortress.ps1            # Suite de comprobación de salud y diagnósticos
│   ├── watchdog.ps1                 # Watchdog de supervisión y autorrecuperación (incluye SnortIDS)
│   ├── setup-snort.ps1              # Integración pasiva de Snort 2.9.x Win64 + Npcap + NSSM
│   ├── snort-notify.ps1             # Watcher push ntfy cifrado con DPAPI vía Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotación y archivado de C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Analizador en tiempo real, estado y reparaciones
│   ├── windows-edition.ps1          # Detección de Home/Pro/Education/Enterprise
│   ├── apply-edition-hardening.ps1  # Hardening reversible según la edición
│   ├── ai_dns_guard.js              # Centinela AI de detección de amenazas y DGA
│   ├── decoy_dns.js                 # Generador de tráfico señuelo y ofuscación
│   ├── setup-unbound.ps1            # Instala el resolutor recursivo (hash verificado)
│   ├── apply-dns-profile.ps1        # Perfiles tor / speed / censorship / privacy
│   ├── rotate-upstream.ps1          # Rotación verificada de upstreams con DNSSEC y rollback
│   ├── tor-bridges.ps1              # Puentes obfs4/snowflake con --verify-config y ControlPort
│   ├── fortress-alerts.ps1          # Alertas externas opt-in por ntfy/Telegram (sin consultas)
│   ├── doh-tor-bridge.js            # Puente DNS-over-HTTPS sobre SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, servicios, watchdog, firewall, integridad
│   ├── watchdog-guard.ps1           # Resucita el watchdog y repara reglas/servicios
│   ├── integrity-check.ps1          # Manifiesto SHA256 y restauración
│   ├── harden-browser-privacy.ps1   # Fingerprint uniforme y cookies aisladas
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 desactivados
│   └── linux/nftables-fortress.sh   # Reglas anti-fuga nftables para Linux (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Lanzador silencioso en segundo plano para Watchdog
│   ├── start_ai_guard.vbs           # Lanzador silencioso para Centinela AI
│   └── start_decoy.vbs              # Lanzador silencioso para Tráfico Señuelo
├── docs/
│   ├── ARCHITECTURE.md              # Documentación técnica y modelo de amenazas
│   ├── EDICIONES-WINDOWS.md         # Matriz por edición y funcionamiento por Ethernet
│   └── WINDOWS_PORT_53_FIX.md       # Explicación a fondo del fix para SharedAccess
├── tools/                           # Scripts utilitarios para migración y hardening avanzado
│   ├── build_master_fortress.js     # Constructor de configuración unificada
│   ├── apply_full_frontier_hardening.js # Optimizador TLS local y amnesic logs
│   ├── apply_maximum_hardening.js   # Inyector de protección Bogus NXDOMAIN y TTL
│   ├── apply_server_security_privacy.js # Restricciones de red privada y rate limiting
│   └── update_adguard_settings.js   # Actualizador selectivo de reglas y bootstraps
├── COMPROBAR_SNORT.cmd              # Comprobación en 1 clic de Snort IDS + The Fortress
├── GESTOR_SNORT.cmd                 # Menú de gestión de Snort IDS (12 opciones)
├── snort-manager.ps1                # Programa de gestión de Snort IDS (estado, alertas, reglas, servicio...)
├── verify_snort.ps1                 # Suite de verificación integral de Snort IDS
├── revert_snort.ps1                 # Reversión limpia de Snort sin tocar AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Guía técnica completa de Snort 2.9.x en Windows 11
├── CHANGELOG.md                     # Registro detallado de versiones y correcciones
├── CONTRIBUTING.md                  # Guía de contribución y estándares del código
├── SECURITY.md                      # Política de seguridad y reporte de vulnerabilidades
├── .gitignore                       # Protección estricta de credenciales, logs y claves
├── LICENSE                          # Licencia MIT
└── package.json                     # Metadatos del proyecto
```

---

## 📚 Wiki Officiell och fullständig dokumentation

All fullständig teknisk dokumentation finns tillgänglig på **[Wiki GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki) Officer**:

* 📖 **[Comprehensive Master Manual of Fortaleza (wiki-adcare)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard)**: Filosofi, hotmodell, diagram och fullständig konfiguration.
* 🏛️ **[Arkitektur och dataflöde](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos)**: Tillfällig sekvensdiagram, RAM optimistisk cache och paketcykel.
* 🔒 **[kryptografi DNSSEC & Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica)**: Kedja av förtroende (KSK / ZSK / RSIG) och neutralisering av kidnappning av Internetleverantörer.
* 🛠️ **[Final Port 53 lösning på Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11)**: `ipnathlp.dll` inverse engineering, `IcsDnsEnabled` användning och uttag skiljedom.
* 🤖 **[Sentinel AI och Seat Traffic](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo)**: Shannons Entropy algoritm för DGA, C2 beacons och slumpmässig jitter (20-55s).
* 🎯 **[Realty Lists och Feds](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia)**: Katalog över aktiva listor, avancerad syntax och dynamiska foder (URLhaus / ThreatFox).
* 🌐 **[Navigation och](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas)**: Encrypled Customer Hello (ECH), deaktivering av LLMNR, NetBIOS och WPAD på Windows.
* 🔎 **[Snort 2.9.x IDS Native till Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11)**: Passiv integration med Npcap och WinDivert, 56 lokala regler, konsolchef, `ntfy`-varningar med hjälp av Tor och omvandling.
* 📡 **[Integration in Router and Mobile Devices](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles)**: Skydd för hela LAN (Smart TV, mobil, konsoler) och mobil VPN (WireGuard / Tailscale).
* ⚡ **[Benchmarks and Performance Tests](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento)**: Lån på 0 ms med optimistisk cache, minneseffekt (< 180 MB) och testskript.
* 🚨 **[Operating and Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery)**: Underhållsförfaranden, Tors rotation och spelböcker med incident.
* 🏫 **[University Networks, VPN och](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red)** Connecting Cortes: En komplett campusdiagnos (*eduroam*), fångna portaler, VPN + DNS och andra nätverksnedskärningar.
* 🔍 **[Test Zero Trust (Zero Faith)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias)**: 8 oberoende och destruktiva tester för att bevisa att allt skydd verkligen fungerar.

---

## 💚 Support Project (Revolution)

Projektet är och kommer att fortsätta vara öppen källkod under MIT licens. Om det är upp till dig
du kan ge direkt till mitt Revolut-konto, utan butiker, licenser
och order med:

**https://revolut.me/jpscalero**

GitHubs **Sponsor**-knapp använder länken som anges på
[`.github/FUNDING.yml`](.github/FUNDING.yml). Ingen catwalk, ingen kundvagn,
eller kundinformation: Donationen är gjord på Revolut och detta förvar är inte
Han får ingenting.

## 🧭 Officiella kanaler (alla på GitHub)

| Vad? | Var där |
|---|---|
| Kod och dokumentation | Denna förvaring och [`docs/`](docs/) |
| Loads | [reaktioner](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Gemenskapsstöd | [frågor](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Bidrag | [Revolut](https://revolut.me/jpscalero) |

Ingen extern webbplats: täcka, teknisk dokumentation och utveckling
De bor på Readme, `docs/` och GitHubs releaser.

## 👤 Författare
* **Jpscalero** - [GitHub](https://github.com/jpscalero)

## 📄 Licens och politik
* **License:** MIT licens. Se [LICENSE](LICENSE)-filen för mer information.
* **historia av** förändringar: Kontrollera [CHANGELOG.md](CHANGELOG.sv.md)
* **Säkerhet och** Rapportering: Kontrollera [SECURITY.md](SECURITY.sv.md)
* **Contribution Guide**: Kontrollera [CONTRIBUTING.md](CONTRIBUTING.sv.md)

---

## 🧭 Projektstatus och faser

| Fas | Innehåll | Staten |
|---|---|---|
| 1. Professionalisering | Reactual CI (PowerShell, Node, config, secrets, docs), problem och PR-mallar, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Produktionskorrigeringar | Network Failsecure, `config/.env` ACL, SHA256 portabel Node, `.cmd` / `.vbs` pitcher och utan slingor | ✅ |
| 3. Integritet och Hardening | `AI_MODE`, Tor krets isolering, Firewall 853 / mDNS, DoH webbläsare, Svit av 27 tester | ✅ |
| 4. Operation | Avinstallera med rollback, icke-nätverkstest, `-DryRun` på installatör, Docker / Linux-profil + `nftables` | ✅ |
| 5. oberoende och skydd | Unbound återkommande, DNS-profiler, kontrollerad rotation, Tor-broar, opt-in-varningar, anti-hanteringsskikt och SHA256-integritet | ✅ |

## 🔒 Sentinel sekretess: AI - läge

Sedinel måste se domäner för att upptäcka DGA och beatoning, och det är dåligt med
Löftet om integritet. `AI_MODE` gör ett uttryckligt åtagande:

| Mode | Vad är med utrustningen | Detektering | Rekommenderad användning |
|---|---|---|---|
| `off` | Inget. | Lokal heuristik | Maximal integritet |
| `local` | Ingenting (modell på `127.0.0.1:11434`) | Lokal modell | med tillräcklig GpU / RAM |
| `aggregate` *(standard)* | Hash med salt + entropi, längd och TLD | Genomsnittlig | Daglig användning |
| `full` | Full domän till Gemini | Hög | Depuration |

## 🧪 Verifiering

```powershell
# Suite completa (requiere administrador)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Tests unitarios del centinela (sin red, sin admin, sin credenciales)
node --test tests/

# Invariantes de configuración (YAML + garantías de privacidad)
python tools/validate_fortress_config.py
```

> **Verification 2026-11-28:** har korrigerat hjärtat slå / ACL av klockhunden,
> tillgång till manifold, enastående NetBIOS och förstärkning av DNS-test.
> Slutresultat: **23/23**. Full rapport, grundorsaker och DNS-gränser
> [docs/VERIFICACION-2026-11-28.md](docs/VERIFICACION-2026-11-28.sv.md).
>
> Med dagens anti-escape-regler löser DNS inte och
> funktionell status är `127.0.0.1` och Failsecure håller den. Avaktivera inte
> Failsecure eller open port 53 utan att revidera hotmodellen.

## 🆘 Om något misslyckas

1. **Utan Internet efter en** förändring: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **utan allmän resolution**: Granska `failsafe.log` nödläge lämnar DNS offentligt.
3. **Tillbaka till helt**: `scripts\uninstall_fortress.ps1` (bevarar data förutom `-RemoveData`).
4. En komplett guide till [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.sv.md).

## 📚 Dokumentation

| Dokument | Innehåll |
|---|---|
| [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.sv.md) | Installation från noll för nybörjare |
| [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.sv.md) | Hem / Pro / Utbildning / Företag, moduler och Ethernet |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.sv.md) | Datadesign och flöde |
| [docs/LIMITS.md](docs/LIMITS.sv.md) | Vad skyddar inte fästningen |
| [docs/THREAT-MODEL.md](docs/THREAT-MODEL.sv.md) | Hotmodell |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.sv.md) | Typiska utmaningar och lösning |
| [docs/ANALYZER.md](docs/ANALYZER.sv.md) | Realtidsanalysator och reparationer |
| [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.sv.md) | Full arkitektur Roadmap (`2.2.1 → 5.0.0`) med utgångskriterier |
| [docs/LINUX.md](docs/LINUX.sv.md) | Linux / Dockerprofil |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.sv.md) | Naturlig integration av Snort 2.9.x Win64 IDS, lokala regler, Tor / `ntfy`-varningar, 1-klickskontroll och resversion |
