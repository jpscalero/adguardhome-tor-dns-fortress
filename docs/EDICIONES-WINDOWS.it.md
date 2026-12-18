# Compatibilità per edizione di Windows e tramite Ethernet

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

Questo documento spiega quali moduli della fortezza vengono abilitati su **Windows Home,
Pro, Education ed Enterprise**, cosa viene saltato su ciascuna edizione e se
tutto funziona quando la macchina è connessa tramite **cavo Ethernet** anziché
Wi-Fi.

> **Riepilogo:** il nucleo DNS/Tor/firewall/failsafe/watchdog è identico su ogni
> edizione. Ciò che cambia è l'hardening nativo di Windows che può essere aggiunto al di sopra.
> Home rimane sul profilo base; Pro, Education ed Enterprise aggiungono moduli di audit
> e verifiche, mai il blocco automatico delle applicazioni.

---

## 1. Come viene rilevata l'edizione

L'installer legge l'edizione reale dal registro di Windows e calcola un
profilo:

```powershell
# See the profile without changing anything
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

Il rilevamento utilizza:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`, `DisplayVersion`, `CurrentBuildNumber` e `UBR`
- `[Environment]::Is64BitOperatingSystem`

Edizioni riconosciute:

| Edizione Windows | EditionID abituale | Profilo | Livello |
|---|---|---|---|
| Home / Core / Single Language | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | Home | 1 |
| Pro | `Professional`, `ProfessionalN` | Pro | 2 |
| Pro for Workstations | `ProfessionalWorkstation` | Pro | 2 |
| Pro Education | `ProfessionalEducation` | Pro | 2 |
| Education | `Education`, `EducationN` | Education | 3 |
| Enterprise | `Enterprise`, `EnterpriseN` | Enterprise | 4 |
| Enterprise LTSC | `EnterpriseS`, `EnterpriseSN` | Enterprise | 4 |
| IoT Enterprise | `IoTEnterprise`, `IoTEnterpriseS` | Enterprise | 4 |
| Windows Server | `ServerStandard`, `ServerDatacenter`, ecc. | Enterprise | 4 (non supportato ufficialmente) |
| Edizione sconosciuta | — | Home (minimo) | 1 |

`Windows 10` e `Windows 11` vengono distinti in base alla build (`22000` o superiore è
Windows 11). La versione (`22H2`, `23H2`, `24H2`, `26H2`...) viene mostrata ma non
cambia il profilo: ciò che determina il comportamento sono l'edizione e le reali capacità del
sistema.

### Forzare un profilo

È possibile richiedere un profilo specifico per test o per un'installazione controllata:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

La forzatura **non inventa capacità**: se un Windows Home viene forzato a
Enterprise, i moduli non supportati da Home vengono comunque saltati. Il profilo
forzato decide soltanto quali moduli disponibili vengono tentati.

Inoltre, un profilo richiesto **non supera mai l'edizione reale**: il `Tier`
effettivo viene ridotto al livello rilevato e il profilo viene mostrato come
`Enterprise (forced, limited to Advanced)`. In questo modo ogni macchina blocca i
profili che non le appartengono, anche se il parametro viene passato manualmente:

| Edizione reale | Profili che può eseguire | Profili che vengono ridotti |
|---|---|---|
| Home | Home (Basic) | Pro, Education ed Enterprise |
| Pro | Home e Pro (fino ad Advanced) | Education ed Enterprise |
| Education | Home, Pro ed Education (fino a Education) | Enterprise |
| Enterprise | Tutti (fino a Enterprise) | — |

Per verificarlo senza modificare nulla:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

Su una macchina Home, Pro o Education l'output mostrerà
`EnterpriseReport: Not available on this Windows edition` e un `Tier` ridotto
nell'intestazione del profilo.

---

## 2. Matrice dei moduli

Legenda: ✅ applicato o verificato; — saltato.

| Modulo | Home | Pro | Education | Enterprise | Cosa fa |
|---|:---:|:---:|:---:|:---:|---|
| **Nucleo DNS/Tor** | ✅ | ✅ | ✅ | ✅ | AdGuard Home, Tor SOCKS5, DoH, `.onion` DNSPort, filtri, cache, firewall anti-leak, failsafe, watchdog, DoH del browser e ACL di `.env`. |
| **Logging del firewall** | — | ✅ | ✅ | ✅ | Abilita la registrazione dei pacchetti bloccati sui profili Domain/Private/Public. |
| **Logging del Client DNS** | — | ✅ | ✅ | ✅ | Abilita il canale `Microsoft-Windows-DNS-Client/Operational` per la diagnostica. |
| **Defender in audit** | — | ✅ | ✅ | ✅ | ASR, Network Protection e Controlled Folder Access in modalità **audit**, senza bloccare le applicazioni. |
| **App Control/WDAC** | — | ✅ | ✅ | ✅ | Verifica la presenza di criteri `.cip` attivi; non li modifica. |
| **BitLocker** | — | ✅ | ✅ | ✅ | Verifica lo stato della crittografia; non abilita BitLocker né genera chiavi. |
| **Hyper-V / Sandbox** | — | ✅ | ✅ | ✅ | Verifica se le funzionalità sono disponibili; non le installa. |
| **AppLocker** | — | — | ✅ | ✅ | Verifica il servizio e i criteri; non blocca le applicazioni. |
| **Credential Guard** | — | — | ✅ | ✅ | Verifica VBS/Credential Guard; non modifica l'avvio. |
| **Application Guard** | — | — | ✅ | ✅ | Verifica se la funzionalità è installata; non la abilita. |
| **Report Enterprise** | — | — | — | ✅ | Genera `edition-hardening.report.json` con tutti gli stati e l'audit. |

### Perché Home non include i moduli Pro

Non è una limitazione artificiale: Windows Home non include l'editor dei Criteri di
gruppo locali (`gpedit.msc`), AppLocker, Credential Guard, BitLocker completo, Hyper-V
o Windows Sandbox. Né supporta le regole ASR di Defender con la stessa
copertura di Pro/Enterprise. Il nucleo della fortezza non dipende da nulla di tutto ciò, quindi Home
funziona perfettamente con il profilo base.

### Perché Pro non include AppLocker o Credential Guard

Microsoft riserva AppLocker e Credential Guard a **Education ed
Enterprise**. Pro dispone di App Control/WDAC, BitLocker, Hyper-V, Sandbox e delle
regole ASR/NP/CFA in audit; per questo il suo profilo è "Advanced", non
"Enterprise".

Controlled Folder Access esiste anche in Home, ma il modulo di audit è abilitato da
Pro in su per non alterare il profilo base di Home. Non viene abilitato in modalità blocco
su nessuna edizione.

### Cosa viene effettivamente applicato

- **Logging del firewall**: modifica `LogBlocked` e la dimensione massima del log. Il valore
  precedente viene salvato per `-Undo`.
- **Logging del Client DNS**: abilita un canale eventi. Se fosse attivo o meno viene salvato
  per `-Undo`.
- **Defender in audit**: se Defender è attivo, aggiunge le regole ASR in `AuditMode`,
  abilita Network Protection in modalità audit (`2`) e Controlled Folder Access in
  modalità audit (`2`). **Non** imposta nulla in modalità blocco.
- **AppLocker, App Control/WDAC, Credential Guard, BitLocker, Hyper-V, Sandbox e
  Application Guard**: sola lettura. Il loro stato viene segnalato e non modificato.
- **Report Enterprise**: JSON con il profilo, i moduli applicati, i moduli saltati,
  le rilevazioni e gli avvisi.

---

## 3. Cosa cambia su ciascuna edizione

### Windows Home — Profilo Basic

- Nucleo completo: DNS locale, Tor, DoH, `.onion`, filtri, firewall, failsafe, watchdog,
  DoH del browser e ACL delle credenziali.
- Nessun modulo di audit di Windows.
- È il profilo consigliato per le macchine domestiche: minore superficie di modifica e le stesse
  garanzie DNS.

### Windows Pro — Profilo Advanced

- Tutto ciò che è incluso in Home.
- Logging del firewall e del client DNS per diagnosticare i blocchi.
- Audit di Defender (ASR/NP/CFA) senza blocchi.
- Verifiche di App Control/WDAC, BitLocker e Hyper-V/Sandbox.

### Windows Education — Profilo Education

- Tutto ciò che è incluso in Pro.
- Verifiche di AppLocker, Credential Guard e Application Guard.
- Utile su macchine didattiche che dispongono già di criteri applicativi.

### Windows Enterprise — Profilo Enterprise

- Tutto ciò che è incluso in Education.
- Report consolidato `edition-hardening.report.json`.
- Mostra lo stato dell'audit avanzato e di ogni funzionalità.
- Non abilita AppLocker/WDAC/Credential Guard automaticamente: in azienda tali
  criteri devono essere distribuiti tramite Intune/GPO e testati prima.

### Edizioni speciali

- **Pro for Workstations**: stesse capacità di Pro per la fortezza.
- **Pro Education**: trattata come Pro; AppLocker/Credential Guard non sono garantiti.
- **Enterprise LTSC / IoT Enterprise**: profilo Enterprise; alcune funzionalità opzionali
  (Application Guard, Store) potrebbero non essere installate. Il report lo indica come
  `not found`.
- **Windows Server**: rilevata come Enterprise, ma il progetto è pensato per
  Windows 10/11 desktop. GoodbyeDPI e i moduli desktop non sono garantiti.

---

## 4. Come viene applicato e ripristinato

L'installer esegue automaticamente:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

Per vedere cosa farebbe senza modificare nulla:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

Se preferisci installare solo il nucleo senza toccare l'hardening nativo, usa
`install_fortress.ps1 -SkipEditionHardening`. L'installer rapido non lo fa
per impostazione predefinita: su Home non ci sono moduli aggiuntivi e su Pro/Enterprise vengono
applicati in modalità audit.

Per ripristinare le modifiche a firewall, Client DNS e Defender:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

Lo stato originale viene salvato in:

```text
C:\AdGuardHome\edition-hardening.state.json
```

Il report leggibile da macchina viene salvato in:

```text
C:\AdGuardHome\edition-hardening.report.json
```

Anche `DESINSTALAR.cmd` esegue `-Undo` automaticamente. Se una modifica non può essere
ripristinata, conserva il file di stato per riprovare e mostra un avviso.

---

## 5. Tutto funziona tramite Ethernet?

**Sì.** Il nucleo della fortezza funziona allo stesso modo su cavo Ethernet e su Wi-Fi. Nessuna
funzionalità dipende dalla scheda wireless:

| Componente | Dipendenza da Ethernet |
|---|---|
| AdGuard Home | Ascolta su `127.0.0.1:53` e `::1:53`; non dipende dall'interfaccia fisica. |
| Tor SOCKS5 | Ascolta su `127.0.0.1:9050`; il traffico esce dalla connessione attiva, che sia Ethernet o Wi-Fi. |
| Tor DNSPort | Ascolta su `127.0.0.1:5350`; risolve `.onion` senza dipendere dall'interfaccia. |
| Firewall anti-leak | Blocca le porte in uscita 53/UDP, 53/TCP, 853/TCP e 5353/UDP; si applica a ogni interfaccia. |
| Failsafe | Configura le schede fisiche attive, inclusa Ethernet. |
| Watchdog | Include `Ethernet` nella sincronizzazione dell'IP locale se il servizio LAN è abilitato. |
| GoodbyeDPI | Opera a livello WinDivert; non distingue Ethernet da Wi-Fi. |
| DoH del browser | È un criterio del browser; non dipende dalla rete. |

### Come l'installer configura Ethernet

1. Elenca le schede con `Get-NetAdapter` il cui stato è `Up`.
2. Esclude quelle che risultano virtuali/Hyper-V.
3. Imposta `127.0.0.1` come DNS IPv4 su ciascuna scheda fisica attiva.
4. Svuota la cache DNS.
5. Il failsafe controlla ogni due minuti e reimposta `127.0.0.1` se DHCP o una VPN
   lo hanno modificato.

Verifica manuale:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

Se la scheda Ethernet compare con `127.0.0.1`, il DNS sta passando attraverso la
fortezza.

### Casi particolari da conoscere

1. **È attiva solo una scheda virtuale** (Hyper-V, VPN, Docker, WSL): l'installer
   esclude quelle virtuali. Se non c'è nessuna scheda fisica `Up`, il DNS non viene
   configurato automaticamente. Collega il cavo o configura il DNS manualmente.
2. **Ethernet con captive portal o 802.1X**: il DNS potrebbe essere impostato su `127.0.0.1`
   prima dell'autenticazione. Se il portale non si carica, disconnettiti e riconnettiti;
   il failsafe ripristinerà la configurazione. Puoi anche eseguire `COMPROBAR.cmd` per
   vedere lo stato.
3. **IPv6**: l'installer configura il DNS IPv4 (`127.0.0.1`). AdGuard ascolta su
   `::1`, ma Windows non riceve automaticamente `::1` come DNS IPv6. Su una rete
   **solo IPv6** devi aggiungerlo manualmente:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
   Sulle normali reti dual-stack funziona IPv4 e le regole del firewall bloccano il DNS
   IPv6 diretto affinché non ci siano perdite.
4. **Router che distribuisce il proprio DNS**: l'installer cambia il DNS **di questo
   PC**, non quello del router. Gli altri dispositivi della LAN continueranno a usare il DNS del router. Per
   proteggere l'intera LAN, il router deve puntare ad AdGuard Home; questo esula da
   questo repository.
5. **Più schede contemporaneamente** (Ethernet + Wi-Fi): il DNS viene configurato su tutte le
   schede fisiche attive. Non c'è conflitto: tutte puntano allo stesso AdGuard locale.
6. **VPN di terze parti**: il failsafe agisce sulle schede fisiche; le schede virtuali della
   VPN vengono escluse. Se la VPN cambia il DNS della scheda fisica e AdGuard
   risponde, il failsafe lo riporta a `127.0.0.1` perché le regole anti-leak bloccano
   il DNS esterno. Se vuoi che la VPN usi AdGuard, imposta anche il DNS della VPN su
   `127.0.0.1`.

---

## 6. Domande rapide

**Home perde funzionalità di privacy?** No. Perde i moduli nativi di hardening di Windows
di cui Home non dispone (AppLocker, Credential Guard, BitLocker, Hyper-V, ecc.), ma
mantiene l'intero nucleo DNS/Tor/firewall/failsafe/watchdog.

**Enterprise è più sicura per la fortezza?** Aggiunge audit e visibilità, non
maggiore anonimato DNS. L'anonimato dipende da Tor e dalla configurazione di AdGuard,
che è la stessa su ogni edizione.

**AppLocker viene abilitato su Enterprise?** Non automaticamente. Viene verificato solo
il suo stato. Abilitare AppLocker senza un criterio testato può impedire ai programmi di
aprirsi.

**Posso usare Ethernet e Wi-Fi contemporaneamente?** Sì. Entrambe le schede fisiche attive
puntano a `127.0.0.1`; il traffico DNS locale raggiunge sempre AdGuard.

**Il watchdog cambia l'IP di `bind_hosts` se cambio rete?** Solo se hai
aggiunto un IP LAN a `bind_hosts` in `AdGuardHome.yaml`. Per impostazione predefinita il modello
ascolta solo su loopback e non necessita di sincronizzazione dell'IP.

---

## Aggiornamento v2.2.9

Questa traduzione si basa sulla versione 2.2.3 conservata nel backup locale. Le novità 2.2.4–2.2.9 (installer verificato SHA-256/Authenticode, notifiche Snort fail-closed via Tor, failsafe DNS tollerante, 55 regole Snort e 12 lingue) sono in [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
