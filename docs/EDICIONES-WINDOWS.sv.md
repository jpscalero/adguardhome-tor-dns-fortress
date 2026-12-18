# Windows och Ethernet redigerar kompatibilitet

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

Detta dokument förklarar vad fästningsmoduler aktiveras i * Windows Home
Pro, utbildning och företag
Datorn är ansluten av **-kabeln Ethernet** istället för WiFi.

> **Sammanfattning:** DNS / Tor / brandvägg / misslyckande / klocka hund kärna är identisk alls
> Utgåvor. Vilka ändringar är den inhemska streckningen av Windows som kan vara
> lägga till ovan. Hem är fortfarande i grundläggande profil Pro, Education and Enterprise
> lägga till revisions- och kontrollmoduler, aldrig automatiska
> ansökningar.

---

## 1. Hur man upptäcker ett problem

Installationsprogrammet läser det faktiska problemet med Windows-registret och beräknar en profil:

```powershell
# Ver el perfil sin cambiar nada
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

Detektionen använder:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`, `DisplayVersion`, `CurrentBuildNumber` och `UBR`
- `[Environment]::Is64BitOperatingSystem`

Reporterade publikationer:

| Windows Edition | Regelbunden redigering | Profil | Tier Tier |
|---|---|---|---|
| Hem / Core / Single Language | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | Hemsidan | 1 |
| Pro | `Professional`, `ProfessionalN` | Pro | 2 |
| Pro för arbetsstationer | `ProfessionalWorkstation` | Pro | 2 |
| Pro Education | `ProfessionalEducation` | Pro | 2 |
| Utbildning | `Education`, `EducationN` | Utbildning | 3 |
| Företag | `Enterprise`, `EnterpriseN` | Företag | 4 |
| Företag LTSC | `EnterpriseS`, `EnterpriseSN` | Företag | 4 |
| IoT Företag | `IoTEnterprise`, `IoTEnterpriseS` | Företag | 4 |
| Windows Server | `ServerStandard`, `ServerDatacenter`, etc. | Företag | 4 (ej officiellt stödd) |
| Okänd utgåva | — | Hem (minst) | 1 |

`Windows 10` och `Windows 11` kännetecknas av en byggnad (`22000` eller mer
Windows 11). Versionen (`22H2`, `23H2`, `24H2`, `26H2`...) visas men visas inte
Ändra profilen: Vad det kommandon är systemets faktiska redigering och kapacitet.

### Bygga en profil

En konkret profil kan begäras för att testa eller för en kontrollerad installation:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

Forzar **uppfinner inte**-kapacitet: om ett Windows-hem tvingas företaga,
moduler som Home inte stöder utelämnas fortfarande. Den påtvingade profilen bestämmer endast
Vilka tillgängliga moduler är avsedda.

En efterfrågad **-profil går aldrig längre än den faktiska**-frågan: effektiv `Tier`
skär till den upptäckta nivån och profilen visas som "Enterprise (tvingad,
begränsat till avancerade) Det är så varje dator blockerar sina profiler.
har ersatts av följande:

| Reactual edition | Profiler du kan köra | Profiler som skärs |
|---|---|---|
| Hemsidan | Hem (Basic) | Pro, utbildning och företag |
| Pro | Home and Pro (upp till avancerad) | Utbildning och företag |
| Utbildning | Hem, Pro och utbildning (upp till utbildning) | Företag |
| Företag | Allt (upp till företag) | — |

Att kontrollera utan att ändra något:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

På en hem-, Pro- eller utbildningsdator visas utgången "EnterpriseReport: Ingen
tillgängligt i det här numret av Windows ` y ` Tier "klippt högst upp
Profil.

---

## 2. Modul matrix

Legend: ✅ tillämpas eller kontrolleras; lt har utelämnats.

| Modul | Hemsidan | Pro | Utbildning | Företag | Vad gör hon? |
|---|:---:|:---:|:---:|:---:|---|
| **DNS / Tor** | ✅ | ✅ | ✅ | ✅ | AdGuard Home, Tor SOCKS5, DoH, DNSPort `.onion`, filter, cache, anti-escape brandvägg, Failsafe, vaka hund, DoH webbläsare och `.env` ACL. |
| **Firewall Record** | — | ✅ | ✅ | ✅ | Det aktiverar registreringen av blockerade paket i Domän / Privata / Offentliga profiler. |
| **registrering DNS klient** | — | ✅ | ✅ | ✅ | Den aktiverar `Microsoft-Windows-DNS-Client/Operational`-kanalen för diagnos. |
| **försvar i** Audit | — | ✅ | ✅ | ✅ | ASR, Network Protection och Controlled Folder Access i **** revisionsläge, utan att blockera applikationer. |
| **App Control / WDAC** | — | ✅ | ✅ | ✅ | Kontrollera aktiv `.cip` Politik ändrar inte dem. |
| **BitLocker** | — | ✅ | ✅ | ✅ | Kontrollera chifferstatusen aktiverar inte BitLocker eller genererar nycklar. |
| **Hyper-V / Sandbox** | — | ✅ | ✅ | ✅ | Kontrollera om egenskaperna är tillgängliga Lägg inte upp dem. |
| **AppLocker** | — | — | ✅ | ✅ | Kontrollera service och policy blockerar inte applikationer. |
| **Creative Guard** | — | — | ✅ | ✅ | VBS / Crete Guard kontrollerar att han inte ändrar sin start. |
| **Application Guard** | — | — | ✅ | ✅ | Kontrollera om funktionen är installerad Slå inte på henne. |
| **Enterprise rapporterar** | — | — | — | ✅ | Genererar `edition-hardening.report.json` med alla stater och revisioner. |

### Varför Home inte bär Pro moduler

Det är inte en artificiell begränsning: Windows Home innehåller inte direktiv redaktör
lokala (`gpedit.msc`), AppLocker, Creative Guard, BitLocker komplett, Hyper-V
Eller Windows Sandbox. Det accepterar inte heller ASR:s försvarsregler med samma
täcker denna Pro / Enterprise. Kärnan i fästningen beror inte på något om
Det, så Home fungerar perfekt med den grundläggande profilen.

### Varför Pro inte har en AppLocker och en Cretal Guard

Microsoft Reserve AppLocker och Creative Guard för **utbildning och företag**.
Pro har App Control / WDAC, BitLocker, Hyper-V, Sandbox och ASR / NP / CFA regler
Som en revision, Det är därför hans profil är "avancerad", inte "följa."

Kontrollerad mappåtkomst finns också hemma men revisionsmodulen
aktiverad från Pro för att undvika att ändra den grundläggande profilen för Home. Ingen aktiverad
blockera läget utan problem.

### Vad som verkligen gäller

- **Firewall Record**: ändrar `LogBlocked` och maximal loggstorlek. Vara
spara ovanstående värde för `-Undo`.
- **registrering DNS Client**: aktiverar en eventkanal. Han håller sin plats om han var
För `-Undo`.
- **Försvara i**-revision: Om Defenders aktiva, lägg till ASR-regler på
`AuditMode`, aktiverat nätverksskydd i revisionsläge (`2`) och kontrollerat
Mapparåtkomst i revisionsläge (`2`). **No** sätter ingenting i block.
- * AppLocker, App Control / WDAC, Creative Guard, BitLocker, Hyper-V, Sandbox och
Ansökningsgardet **: Bara att läsa. Han har rapporterats och hans status är oförändrad.
- **Enterprise rapporterar**: JSON med profil, tillämpade moduler, moduler
och varningar.

---

## 3. Vilka förändringar i varje fråga

### Windows Home - Grundläggande profil

- Full kärna: Lokal DNS, Tor, DoH, `.onion`, filter, brandvägg, misslyckande,
klocka hund, DoH webbläsare och ACL referenser.
- Inga Windows-revisionsmoduler.
- Det är den bästa profilen för inhemsk utrustning: mindre förändringsområde och
samma DNS-garantier.

### Windows Pro - Avancerad profil

- Hela hemmet sak.
- Brandvägg och DNS-klientregistrering för att diagnostisera block.
- Lås upp försvarsrevision (ASR/NP/CFA).
- Kontrollera App / WDAC, BitLocker och Hyper-V / Sandbox-kontroller.

### Windows Education - Utbildningsprofil

- Hela Pro sak.
- Kontroller av AppLocker, Creative Guard och Application Guard.
- Användbart i utbildningsteam där verkställighetspolicyer redan finns.

### Windows Enterprise - Företagsprofil

- Hela utbildningen sak.
- Konsoliderad rapport `edition-hardening.report.json`.
- Den visar statusen för avancerad revision och all kapacitet.
- Aktivera inte AppLocker / WDAC / Creative Guard automatiskt: med ett företag som
Politiken måste användas med Intune/GPO och testas tidigare.

### Specialutgåvor

- **Pro för arbetsstationer**: samma färdigheter som Pro för fästningen.
- **Pro Education**: Det behandlas som Pro. AppLocker / Creative Guard saknas
garanterat.
- **Enterprise LTSC / IoT Enterprise**: Företagsprofil vissa egenskaper
Valfri (Application Guard, Store) får inte installeras. Rapporten
Reformer som `no encontrado`.
- **Windows Server**: Detekterades som Enterprise men projektet ansågs
för Windows 10/11 Desktop. GoodbyeDPI och dess moduler garanteras inte
skrivbord.

---

## 4. Hur det appliceras och vänds

Installationsprogrammet ringer automatiskt:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

För att se vad jag skulle göra utan att ändra något:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

Om du föredrar att bara installera kärnan och inte röra den inhemska härdningen, använd
`install_fortress.ps1 -SkipEditionHardening`. Den enkla installatören gör inte av
Defekt: På hemmaplan finns inga ytterligare moduler och på Pro/Enterprise tillämpas de på
Audit.

Att vända utmaningar till brandvägg, DNS-klient och försvar:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

Den ursprungliga statusen sparas på:

```text
C:\AdGuardHome\edition-hardening.state.json
```

Den maskinläsbara rapporten sparas på:

```text
C:\AdGuardHome\edition-hardening.report.json
```

`DESINSTALAR.cmd` kör också `-Undo` automatiskt. Om någon förändring inte
Det kan vändas, bevarar statusfilen för att retry och varnar.

---

## 5. Fungerar allt för Ethernet?

**Yeah.** Fästningskärnan fungerar också med Ethernet-kabeln som med
WiFi. Ingen funktion beroende av den trådlösa adaptern:

| Komponent | Ethernet enhet |
|---|---|
| AdGuard Home | Lyssna på `127.0.0.1:53` och `::1:53` Det beror inte på det fysiska gränssnittet. |
| Tor SOCKS5 | Lyssna på `127.0.0.1:9050`-trafiken går igenom en aktiv anslutning, vare sig det är Ethernet eller WiFi. |
| Tor DNSPort | Lyssna på `127.0.0.1:5350` Löser `.onion` utan beroende av gränssnitt. |
| Firewall anti-escape | Det blockerar utgående portar 53 / UDP, 53 / TCP, 853 / TCP och 5353 / UDP. tillämpas på alla gränssnitt. |
| Failsafe | Konfigurera aktiva fysiska adaptrar inklusive Ethernet. |
| Watchdog | Inkludera `Ethernet` i lokal IP-synkronisering om LAN-tjänsten aktiveras. |
| GoodbyeDPI | Den fungerar på WinDivert nivå. skiljer inte Ethernet från WiFi. |
| DoH webbläsare | Det är en webbläsare direktiv. Det beror inte på nätverket. |

### Hur man konfigurerar Ethernet installer

1. Uppkallad med `Get-NetAdapter` med `Up` status.
2. Exkluderar de som ser virtuella ut / Hyper-V.
3. Det sätter `127.0.0.1` som en IPv4 DNS i varje aktiv fysisk adapter.
4. Purge DNS cache.
5. Failsafe kontrollerar vartannat minut och sätter `127.0.0.1` tillbaka om DHCP eller
En VPN har förvandlats.

Manuell kontroll:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

Om Ethernet-adaptern visas med `127.0.0.1` passerar DNS genom
styrka.

### Särskilda fall du måste veta

1. **Det finns bara en aktiverad virtuell** adapter (Hyper-V, VPN, Docker, WSL): och
installatören utesluter virtuella. Om det inte finns någon `Up` fysisk adapter, gör vi inte det.
DNS-konfiguration automatiskt. Anslut kabeln eller konfigurera DNS för hand.
2. **Ethernet med captive portal eller 802.1X**: DNS kan stanna hos `127.0.0.1`
innan jag autentiserar dig. Om portalen inte laddar, kopplar och återansluter
Failsecure kommer att återställa konfigurationen. Du kan också springa
`COMPROBAR.cmd` för status.
3. **IPv6**: Installationsprogrammet ställer in DNS IPv4 (`127.0.0.1`). AdGuard lyssnar på
`::1` men Windows får inte `::1` som DNS IPv6 automatiskt. Ett nätverk
**IPv6 - endast** bör läggas till för hand:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
På vanliga dubbla stoppnätverk blockerar IPv4-verk och brandväggsregler
DNS IPv6 direkt så att det inte finns någon flykt.
4. **Router med sin egen DNS**: Installationsprogrammet ändrar DNS * från detta
PC *, inte routerns. Andra LAN-enheter fortsätter att använda DNS
Routern. För att skydda hela LAN bör routern rikta sig till AdGuard Home.
Det är utanför detta förvar.
5. **Flera kort på en gång** (Ethernet + WiFi): DNS är inställda alls
aktiva fysiker. Ingen konflikt: Alla pekar på samma lokala AdGuard.
6. **VPN från tredje part**: Failsafe agerar på fysiska adaptrar. och
Virtuella VPN-adaptrar är ute. Om VPN ändrar DNS från
Fysisk adapter och AdGuard svarar, Failsafe återvänder till `127.0.0.1`
Eftersom anti-flyktsregler blockerar den externa DNS. Om du vill att VPN ska använda
AdGuard ställer också in VPN DNS till `127.0.0.1`.

---

## 6. Snabba frågor

**Home förlorar sekretessfunktioner?** Nej. Förlora inhemska härdningsmoduler
Windows som hem inte har (AppLocker, Creative Guard, BitLocker, Hyper-V,
) men bevarar hela DNS / Tor / brandvägg / misslyckande / vakthund kärna.

**är företag säkrare för fortet?** Lägg till revision och synlighet,
Inga fler DNS anonymitet. Anonymiteten beror på Tor och konfigurationen av
AdGuard, det är samma sak i varje fråga.

**aktiveras AppLocker på Enterprise?** Nej automatiskt. Kolla bara hans
status. Aktivera AppLocker utan en beprövad policy kan hindra dem från att öppna program.

**Kan jag använda Ethernet och WiFi samtidigt?** Yeah. Både aktiva fysiska adaptrar
Poäng till `127.0.0.1` lokal DNS-trafik kommer alltid till AdGuard.

**Ändra `bind_hosts`s IP om nätverket ändras?** endast om det läggs till
IP LAN till `bind_hosts` på `AdGuardHome.yaml`. Som standard mallen lyssnar
endast vid loopback och kräver inte IP-synkronisering.
