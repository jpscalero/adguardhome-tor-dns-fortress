# 🟢 Superenkel Installation (För Nybörjare — 3 Klick)

[English](INSTALACION-FACIL.en.md) · [Español](INSTALACION-FACIL.md) · [Français](INSTALACION-FACIL.fr.md) · [Deutsch](INSTALACION-FACIL.de.md) · [Português](INSTALACION-FACIL.pt.md) · [Italiano](INSTALACION-FACIL.it.md) · [Polski](INSTALACION-FACIL.pl.md) · [Русский](INSTALACION-FACIL.ru.md) · [中文](INSTALACION-FACIL.zh.md) · [العربية](INSTALACION-FACIL.ar.md) · [Ελληνικά](INSTALACION-FACIL.el.md) · [Svenska](INSTALACION-FACIL.sv.md)

Den här guiden är utformad för personer som **aldrig har använt GitHub, PowerShell eller Tor**.
Du behöver inte skriva ett enda kommando eller kunna programmering: bara **ladda ner, packa upp och dubbelklicka**.

> [!TIP]
> **Supersnabb sammanfattning på 3 klick (v3.0.0):**
> 1. Ladda ner `fortress-v3.0.0.zip` från [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (eller klicka på den gröna knappen **`Code` → `Download ZIP`**).
> 2. Högerklicka på ZIP-filen → **`Extrahera alla...`** → **`Extrahera`**.
> 3. Öppna mappen och **dubbelklicka på `INSTALAR-TODO.cmd`** → klicka på **`Ja`** i Windows-rutan och vänta tills det är klart.
>
> **Hur kontrollerar man att allt fungerar?** Dubbelklicka på `COMPROBAR.cmd` (ska visa `29/29 OK`).  
> **Hur tar man bort allt om man ångrar sig?** Dubbelklicka på `DESINSTALAR.cmd` så återställs Windows exakt som innan.

> **Snabba vanliga frågor för nybörjare:**
> - **Blir internet, YouTube eller spel långsammare?** Nej. Din vanliga surf och dina videor går INTE genom Tor; bara DNS-frågor (som dessutom sparas i RAM-cache på **0 ms**).
> - **Är det normalt att Windows visar en blå varning "Windows skyddade din dator"?** Ja, det händer i alla kostnadsfria GitHub-projekt utan betald kommersiell signatur. Klicka på **Mer information → Kör ändå**. Alla nedladdade program verifieras automatiskt med kryptografiskt fingeravtryck **SHA-256**.
> - **Måste jag installera Snort eller den avancerade AI:n Fortress XDR?** Nej, de är **100 % valfria**. I slutet frågar installeraren om du vill ha Snort; tryck `N` om du bara vill ha det grundläggande DNS-skyddet.

> Alltid ladda ner filerna från detta officiella förvar eller från
> officiella sidor av AdGuard, Tor och GoodbyeDPI listas nedan. Använd inte
> kopior av tredje part.

> Om du redan vet hur du hanterar Windows, använd den tekniska delen av
> [Readme](../README.sv.md). Den här guiden gör samma sak men förklarar varje klick.

> **Windows Home, Pro, Education eller Enterprise:** har inget att välja. och
> installatören upptäcker din redigering och tillämpar en lämplig profil. Hem vistelser
> och Enterprise lägger till fler kontroller, men DNS / Tor-kärnan är
> samma. Det fungerar också av **Wi-Fi eller** Ethernet-kabel. Detaljer
> [EDICIONES-WINDOWS.md](EDICIONES-WINDOWS.sv.md).

---

## Vad ska du installera

| Agenda | Vad är hans användning? | Obligatoriskt? |
|---|---|---|
| **AdGuard Home** | Det filtrerar reklam, skadlig kod och telemetri från hela datorn. Det är centrum för fästningen. | Ja ja ja ja ja |
| **Tor** | Gör DNS-frågor kommer ut med tre krypterade servrar, så din operatör ser inte vilka domäner du ansöker om. | Ja ja ja ja ja |
| **GoodbyeDPI** | Det hjälper dig att din operatör inte blockerar trafikinspektionssidor (DPI). | Rekommenderas |
| **Node.js portabel** | Det matar mejlen som upptäcker misstänkta domäner och duetttrafikgeneratorn. | Rekommenderas |

**Viktig:**denna fästning skyddar**DNS konsultationer** ("
Och inte all din surfning. Din vanliga webbtrafik och
Videor går inte igenom Tor. Vad du får är din operatör inte ser vad
domäner lösa och att reklam och skadlig kod blockeras innan
Anslut.

---

## Innan vi börjar

Du behöver:

- En dator med **Windows 10 eller 11 64-bitars**.
- Ett Windows-konto med tillstånd från **-administratören**.
- **Internetanslutning** (för att ladda ner program).
- Mellan **20 och 40 minuter**.
- Din Windows-användares lösenord, om Windows vill ha det genom att ladda upp
tillstånd.

Sätt honom inte i ett arbetslag som styrs av ditt företag: politik
Företag kan blockera DNS förändring. Det är inte kompatibelt med
**mobil åtkomstpunkt** Windows (installationsprogrammet inaktiverar `SharedAccess`,
). USB tipping fungerar.

---

## Installation på ett steg (rekommenderas)

1. Ladda ner det här lagret och unbuy det var som helst (till exempel)
`C:\fortaleza`).
2. Dubbelklicka **`INSTALAR-TODO.cmd`**.
3. Acceptera Windows meddelande.
4. Vänta. I slutet öppnas `C:\AdGuardHome\PANEL-CREDENCIALES.txt` för att se
användar- och panellösenord.

`INSTALAR-TODO.cmd` nedladdning endast från officiella sidor:

| Agenda | Vad gör installatören göra |
|---|---|
| AdGuard Home | Ladda ner, dekomprimera och skapa din användare utan att öppna din webbläsare |
| Tor Tor Tor Tor | Ladda ner och lämna Expert Bundle på `C:\Tor` |
| GoodbyeDPI | Ladda ner och lämna den på `C:\GoodbyeDPI` (rekommenderad) |
| Node.js portabel | Installera dem i `C:\AdGuardHome` (tillval) |

Applicera sedan fästningen, installera tjänsterna och kontrollera resultatet.
Fråga i slutet om du vill ha **Snort** (tillval). Om du säger nej, jag vet inte.
Installera något om Snort.

Panelens lösenord förblir på `C:\AdGuardHome\PANEL-CREDENCIALES.txt` och
`config\.env`. **är inte skrivet i installationsloggarna.** Inget behov
Använd `C:\fortaleza`: Installeraren fungerar från någon mapp.

## 6 steg manuell granskning (avancerad)

1. Ladda ner detta förvar och dekomprimera det till `C:\fortaleza`.
2. Installera AdGuard Home och skapa din användare i guiden.
3. Uncompress Tor på `C:\Tor`.
4. Uncompress GoodbyeDPI på `C:\GoodbyeDPI` (rekommenderas).
5. Dubbelklicka `INSTALAR.cmd` och vänta.
6. Kontrollera att allt är grönt med `COMPROBAR.cmd`.

---

## Steg 1 - Ladda ner förvaret (utan git)

1. Öppna denna adress till din webbläsare:
<https://github.com/jpscalero/adguardhome-tor-dns-fortress>
2. Tryck på den gröna knappen **`Code`**och välj**`Download ZIP`**.
3. Öppna din mapp **Loads**. Se en fil som heter
`adguardhome-tor-dns-fortress-main.zip`.
4. Högerklicka och välj **för att extrahera allt.**. På Windows 11 kan
Var inuti **Visa fler** alternativ.
5. I fönstret som visas, radera vägen som sätter och skriver exakt:

   ```text
   C:\fortaleza
   ```

6. Tryck **Extract**.
7. Öppna `C:\fortaleza` och kontrollera att insidan är `INSTALAR.cmd`.
`COMPROBAR.cmd` och `scripts` mappen.

> Om inuti `C:\fortaleza` ser du en annan mapp som kallas
> `adguardhome-tor-dns-fortress-main`, gå in i den och flytta * alla hans
> Innehåll  en uppnivå, så att `C:\fortaleza\INSTALAR.cmd` existerar.
> Installatören behöver den exakta vägen.

Inget GitHub-konto eller installera något mer för detta steg.

---

## Steg 2 - Installera AdGuard Home och skapa din användare

AdGuard Home är programmet som filtrerar DNS. Vi sätter dem först för deras
Wizard skapar panelens lösenord Fortets installatör
Återanvändning.

> Om du föredrar att inte ladda ner den för hand kan `INSTALAR.cmd` också ladda ner eller
> uppdatera `AdGuardHome.exe` (`v1.0.2`, kontrollerad av SHA-256) automatiskt
> På `C:\AdGuardHome` och låt dig veta hur du öppnar din assistent.

1. Öppna <https://github.com/AdguardTeam/AdGuardHome/releases/latest>.
2. I **-tillgångarna**-avsnittet, ladda ner filen
**`AdGuardHome_windows_amd64.zip`** (64 bit).
3. Öppna nedladdningsmappen, högerklicka på ZIP och välj
**extraherar allt...**.
4. Han skriver som sin destination:

   ```text
   C:\AdGuardHome
   ```

5. Tryck **Extract**. Kontrollera det är sant.
`C:\AdGuardHome\AdGuardHome.exe`.
6. Gör **högerklicka på** i `AdGuardHome.exe` och välj
**Kör som** chef.
7. Om blå meddelande **visas "Windows skyddade din dator"**, tryck
**Mer information → Kör dock**. Det är normalt med program.
Unloaded från GitHub utan kommersiell signatur.
8. Ett svart fönster öppnas och inom några sekunder kommer din webbläsare att vara
`http://127.0.0.1:3000`. Om det inte öppnar sig, skriv den adressen på
webbläsare.
9. Slutföra en assistent:
   - Det skapar en **-användare** (t.ex. `admin`).
   - Skapa ett **lösenord**och**registrera dig för**. Du behöver henne dubbelt så mycket.
   - Lämna de alternativ som kommer som standard.
   - Om du frågar om DNS-port och säger 53: s upptagen, välj
**5353** fortsätter. Installationsprogrammet fixar dem senare.
10. I slutet av det ser du AdGuard Home-panelen. **Stäng det svarta fönstret**
(program, men inte webbläsare) med `Ctrl+C` eller med `X`. Ja.
Fråga om du vill avsluta arbetet med batch, säg ja.
11. Kontrollera att filen har skapats
`C:\AdGuardHome\AdGuardHome.yaml`. Om det inte finns, upprepa hans assistent.

> **Installera inte för närvarande AdGuard Home som tjänst. Det är vad** är upp till.
> `INSTALAR.cmd` i slutet, när konfigurationen är klar.

---

## Steg 3 - Uncompress Tor på `C:\Tor`

1. Öppna <https://www.torproject.org/download/tor/>.
2. I **Expert Bundy**Section, ladda ner**Windows** version. Ingen
Ladda ner Tor Browser: för denna guide behöver du *Expert Bundle*, som
inkluderar `tor.exe`.
3. Unzip ZIP.
4. Skapa `C:\Tor`-mappen och flytta innehållet där så att de finns
exakt:

   ```text
   C:\Tor\tor.exe
   ```

Om ZIP skapar en undermapp med ett långt namn, gå in och flytta
**alla** till `C:\Tor`.

Du behöver inte köra `tor.exe` för hand: Installationsregistren som
Service och rippa ut det.

---

## Steg 4 - GoodbyeDPI (rekommenderad, icke-krävd)

GoodbyeDPI hindrar vissa operatörer från att blockera DPI-sidor. Om din anslutning
Det fungerar bra och inte censureras, du kan missa det här steget. DNS och Tor
De kommer att fungera på samma sätt, men den slutliga kontrollen visar en `FAILED` på avsnitt 7.
Det förväntas och påverkar inte DNS integritet.

1. Öppna <https://github.com/ValdikSS/GoodbyeDPI/releases/latest>.
2. Ladda ner `.zip`-filen från utgåvan (inte källkod).
3. Unzip innehållet i:

   ```text
   C:\GoodbyeDPI
   ```

4. Kontrollera att inuti är `goodbyedpi.exe` och någon fil som kallas
`service_install....cmd`.
5. Vissa antivirus markerar GoodbyeDPI eller dess `WinDivert` förare som en misstänkt.
Det är en falsk positiv känd för sin typ av teknik. Om ditt antivirus
Det blockerar honom, du kan utelämna detta steg.
6. Om du spelar anti-värme (Valor / Vanguard, Easy AntiCheat,
BattlEye), GoodbyeDPI kan störa. Det är så du räknar det: DNS och Tor
Håll skydda dig själv.

---

## Steg 5 - Kör installatören

1. Öppna `C:\fortaleza`.
2. Gör **dubbelklicka**i**`INSTALAR.cmd`**.
3. Om Windows visar **"Windows skyddade din dator"**, tryck
**Mer information → Kör dock**. Noteringen kommer att visas efter
**användarkontokontroll**: Tryck**Si**. Om meddelandet inte visas,
högerklicka på `INSTALAR.cmd` och välj **för att köra som**-chef.
4. Ett blått fönster öppnas. Det är något med:

   ```text
   [1/5] Preparando el usuario y la contrasena del panel...
   [*] Leyendo el usuario creado por AdGuard Home...
   Escribe la contrasena del panel para 'admin':
   ```

5. Skriv * * samma lösenord som du skapade på AdGuards assistent
Home  och tryck på `Enter`. Han måste fråga två gånger för att undvika misstag. medan
Skriv och du kommer inte att ha något på skärmen: Så här skyddar du dem.
lösenord. Om `config\.env` redan fanns kommer hon aldrig att fråga igen.
6. Installationsprogrammet gör resten bara:
   - för att ladda ner eller uppdatera AdGuard Home (`v1.0.2`, kontrollerad av SHA-256) om det saknas eller för närvarande föråldras.
   - kopierar din användare till den bepansrade konfigurationen;
   - skapa `config\.env` med dina referenser
   - Ladda ner Node Portable om du saknas
   - neutraliserar port 53:s kapning
   - Konfigurera utrustningens DNS till `127.0.0.1`
   - skapar anti-escape brandväggsregler;
   - registrera vakthunden, Failsecure, Analyzer och verifierad rotation (opt-in);
   - säker `ControlPort 9051` på Tor för brodiagnoser
   - lägger till de saknade opt-in 2.1.0-nycklarna till `config\.env` utan att röra dina referenser.
   - installera och starta tjänster av AdGuard Home och Tor.
   - kör slutlig kontroll (28 poäng).

7. I slutet kommer AdGuard Home-panelen att öppnas i webbläsaren. Ange med
Användaren och lösenordet du skapade.

Första gången kan ta flera minuter eftersom AdGuard laddar ner listorna
Att blockera genom Tor. Det är normalt att slutkontrollen är sen eller att
Någon punkt går ut i gul / röd: Vänta två minuter och spring
`COMPROBAR.cmd`.

### Vad varje resultat innebär

- **`OK` Green**: Denna punkt fungerar.
- **`AVISO` i gult**: En valfri modul är inte aktiv (till exempel
Seninel om du inte har installerat Node). DNS är fortfarande skyddad.
- **`FAILED` i Red**: Det är en dålig punkt. Titta på avsnittet.
[Om något misslyckas](#om-något-är-fel).

---

## Steg 6 - Kontrollera när du vill

1. Öppna `C:\fortaleza`.
2. Dubbelklicka **`COMPROBAR.cmd`**.
3. Acceptera en administratörs meddelande.
4. I slutet får du en översikt:

   ```text
   ✅ TODAS LAS PRUEBAS SUPERADAS (27/27): FORTALEZA 100% ACTIVA
   ```

eller

   ```text
   ✅ NÚCLEO CRÍTICO PROTEGIDO (25/27 servicios OK, 2 avisos...)
   ```

Den andra meningen är inte ett fel: innebär att DNS och Tor fungerar och att
Bara en valfri modul.

### Snabba manuella kontroller

Öppna panelen på <http://127.0.0.1:3000>.  filter bör visas på
Aktiva listor. Vid **→ DNS** konfiguration bör läget vara `parallel` och
uppströms bör börja med `https://`.

Om du vill se blocket i aktion, öppna en konsol och spring:

```powershell
nslookup doubleclick.net 127.0.0.1
```

Svaret ska vara `0.0.0.0` eller ett obefintligt domänfel. Om du kommer tillbaka
En offentlig IP, listorna har ännu inte laddats eller AdGuard använder inte
Det är rätt.

---

## Om något är fel

### Windows skyddade din dator eller "Windows har blockerat den här appen"

Tryck på **Mer information → Run men**. Det händer för att
filer hämtas från GitHub och har inget kommersiellt tecken på betalning.

### "Kan inte ladda filen... eftersom utförandet av skript är inaktiverat

Kör inte `.ps1` genom dubbelklickning. Använd alltid `INSTALAR.cmd`,
`COMPROBAR.cmd` eller `DESINSTALAR.cmd`: De bedriver politiken
kör utan att ändra systemkonfiguration.

### Installationsprogrammet säger att vi saknar `C:\AdGuardHome\AdGuardHome.yaml`

Du har inte slutfört AdGuard Homes assistent ännu. Gå tillbaka till
[steg 2](#steg-2---installera-adguard-home-och-skapa-din-användare), skapa användare och
Stäng det svarta fönstret. Sedan upprepade han `INSTALAR.cmd`.

### "port 53's busy" eller AdGuard startar inte

Windows `SharedAccess` (ICS) reserverar port 53. `INSTALAR.cmd` lo
Om något återaktiverar det (en uppdatering, en åtkomstpunkt)
mobil), re-run `INSTALAR.cmd`Det är säkert att säga det igen.

### Jag har slut på internet efter installation

1. Vänta 30 sekunder: Tjänsterna kan starta.
2. Kör `COMPROBAR.cmd` och se om AdGuard Home och Tor är gröna.
3. Om det fortfarande saknas, öppna `C:\fortaleza` och driva detta kommando på en
PowerShell **konsol som** manager:

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\failsafe-dns.ps1 -Restore
   ```

Det returnerar DNS till automatiska och inaktiverar anti-escape regler. Det är det
Säkerhetsnät: Radera inte någonting.

### Panelen öppnar inte på `http://127.0.0.1:3000`

Öppna en PowerShell **konsol som** chef och check service:

```powershell
Get-Service AdGuardHome
Start-Service AdGuardHome
```

Om ingen tjänst finns, kör `INSTALAR.cmd` igen.

### Sedinel går ut på AVISO och panelen fungerar

Mest troligt att lösenordet som sparas på `config\.env` inte matchar
Panelen. Öppna `C:\AdGuardHome\config\.env` med  notblock,
fixar och håller `ADGUARD_PASSWORD=`-linjen. Återställ sedan utrustningen till
Att vakthunden startar meningen med rätt lösenord.

### GoodbyeDPI är inte installerat eller antivirus blockerar det

Det är valfritt. Du kan utelämna det: DNS och Tor fortsätter att arbeta. Om
Markera punkt 7 i rött, förväntat.

### Windows mobila åtkomstpunkt fungerar inte längre

Det är ett känt resultat av att inaktivera `SharedAccess`. USB tipping
Det är bra. Om du behöver en mobil åtkomstpunkt, kör
`DESINSTALAR.cmd` och återaktivera tjänsten med:

```powershell
Set-Service SharedAccess -StartupType Manual
Start-Service SharedAccess
```

### Jag vill komma tillbaka.

1. Öppna `C:\fortaleza`.
2. Dubbelklicka **`DESINSTALAR.cmd`**.
3. Acceptera en administratörs meddelande och bekräfta.

Undo uppgifter, brandvägg regler, DNS och politik
webbläsare. **Avinstallera inte** AdGuard Home Tor ni GoodbyeDPI och bevara din
data och register. Om du vill radera dem också, kör från PowerShell **som** manager:

```powershell
powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\uninstall_fortress.ps1 -RemoveData
```

---

## FAQ

### Får det all min navigering genom Tor?

Nej. Tor används för DNS och för AdGuard att ladda ner sina listor
från blockaden. Din webbläsare fortsätter att ansluta direkt till webbplatserna. för att
surfa Tor du behöver Tor Browser, det är ett annat program.

### Varför tar första sidan ett tag längre?

Varje kontor som inte är cache korsar tre Tor språng (mellan 200 och 800)
). AdGuards cache svarade med 0 mer för domäner
gemensamma.

### Kan jag använda mobil eller Smart TV med detta skydd?

Ja, men den här guiden ställer bara in utrustningen som har inrättats. För hela nätverket
DNS bör öppnas på lokal IP och routerns DHCP bör ändras. Det är ett steg.
avancerade och förblir ur denna guide.

### Vad är `config\.env` och varför ska jag inte dela det?

Det är filen där du sparar lösenordet från panelen och om du ställer in det,
Geminis nyckel. Den som läser det kan styra din DNS. Installatören
Ta ut generiska tillstånd, men lägg inte upp dem till GitHub och träffa dem i en chatt.

### Vilket sätt för IA är på plats?

I en ny installation använder den enkla installatören `AI_MODE=off`: Seninel
endast tillämpa lokala regler och **skickar inte någon domän till** Internet. Det är rätt.
Du hade en `config\.env`, din väg kvar. Om du har en IA-analys, redigera
`C:\AdGuardHome\config\.env` och välj `aggregate` (endast en salt hash går ut) eller
`full` (fullständig domän endast för rening). Återställ sedan utrustningen:
Watchdog startar sentinel bara genom att starta Windows.

### Kan jag uppdatera förvaret utan att förlora konfigurationen?

Ja. Ladda ner den nya ZIP, använd den i en annan mapp och kopierar bara den
Repository filer du vill uppdatera (`scripts`, `launchers`,
`docs`). Kopiera inte om `C:\AdGuardHome\AdGuardHome.yaml` eller
`C:\AdGuardHome\config\.env`: Det är din information och referenser. Senare
Reformerar `INSTALAR.cmd` igen behåller vad som redan finns.

---

## Filer som skapar installationsprogrammet

| Route | Vad är det? |
|---|---|
| `C:\AdGuardHome\AdGuardHome.yaml` | AdGuard Home bepansrad konfiguration. |
| `C:\AdGuardHome\config\.env` | Panelkrediter och Sentinelläge. |
| `C:\AdGuardHome\AdGuardHome.yaml.bak-...` | Backup din tidigare konfiguration. |
| `C:\AdGuardHome\watchdog.heartbeat` | vakthundens tecken på livet. |
| `C:\AdGuardHome\failsafe.log` | DNS Security Network Record. |
| `C:\AdGuardHome\logs\` | The sentinel och decoy records. |

Ta inte bort `config\.env` och `AdGuardHome.yaml` om du vill bevara
installation.

---

## Valfri cape: Snort 2.9.x ids på Windows 11

Om du också vill ha passiv nätverksövervakning (Nmap scans, SSH, RDP, DNS / DoT, WPAD, mDNS / LLMNR) med Tors `ntfy`-varningar:

1. Installera **Npcap** (med *Loopback Support*) och **Snort 2.9.x Win64** på `C:\Snort`.
2. Han springer som administratör:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Kontrollera allt med dubbelklickande **`COMPROBAR_SNORT.cmd`**. För att ta bort endast Snort utan att röra AdGuard / Tor / GoodbyeDPI, kör `revert_snort.ps1` ([SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.sv.md)).
