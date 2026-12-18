# Windows- und Ethernet-Bearbeitungskompatibilität

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

Dieses Dokument erklärt, welche Festungsmodule in * * Windows Home aktiviert sind,
Pro, Bildung und Enterprise
Der Computer wird durch **-Kabel-Ethernet** anstelle von WiFi verbunden.

> **Zusammenfassung:** der DNS / Tor / Firewall / Ausfall / Watch Dog Kern ist identisch
> Editionen. Was sich ändert, ist das native Dashing von Windows, das
> oben hinzufügen. Home bleibt im Basisprofil Pro, Education und Enterprise
> Audit- und Prüfmodule hinzufügen, niemals automatisch
> Anwendungen.

---

## 1. Wie man ein Problem erkennt

Der Installer liest das eigentliche Problem der Windows-Registrierung und berechnet ein Profil:

```powershell
# Ver el perfil sin cambiar nada
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

Der Nachweis verwendet:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`, `DisplayVersion`, `CurrentBuildNumber` und `UBR`
- `[Environment]::Is64BitOperatingSystem`

Berichtete Veröffentlichungen:

| Windows Edition | Regelmäßiges Edit | Profil | Tier |
|---|---|---|---|
| Home / Kern / Einzelsprache | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | Zuhause | 1 |
| Prod. | `Professional`, `ProfessionalN` | Prod. | 2 |
| Pro für Arbeitsplätze | `ProfessionalWorkstation` | Prod. | 2 |
| Pro Education | `ProfessionalEducation` | Prod. | 2 |
| Bildung | `Education`, `EducationN` | Bildung | 3 |
| Unternehmen | `Enterprise`, `EnterpriseN` | Unternehmen | 4 |
| Unternehmen LTSC | `EnterpriseS`, `EnterpriseSN` | Unternehmen | 4 |
| IoT Enterprise | `IoTEnterprise`, `IoTEnterpriseS` | Unternehmen | 4 |
| Windows Server | `ServerStandard`, `ServerDatacenter` usw. | Unternehmen | 4 (nicht offiziell unterstützt) |
| Unbekannte Ausgabe | — | Zuhause (mindestens) | 1 |

`Windows 10` und `Windows 11` unterscheiden sich durch einen Build (`22000` oder mehr)
Windows 11 Die Version (`22H2`, `23H2`, `24H2`, `26H2`...) wird gezeigt, aber nicht
Ändern Sie das Profil: Was es befiehlt, ist die tatsächliche Bearbeitung und die Fähigkeiten des Systems.

### Aufbau eines Profils

Ein konkretes Profil kann zum Testen oder für eine kontrollierte Installation angefordert werden:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

Forzar **erfindet keine** Fähigkeiten: Wenn ein Windows Home zu Enterprise gezwungen wird,
Module, die Home nicht unterstützt, werden immer noch weggelassen. Das Zwangsprofil entscheidet nur
welche verfügbaren Module vorgesehen sind.

Außerdem geht ein angefordertes **-Profil nie über das eigentliche**-Problem hinaus: Wirksames `Tier`
Kürzungen der erkannten Ebene und des Profils erscheinen als 'Enterprise (erzwungen),
beschränkt auf Fortgeschrittene. So blockiert jeder Computer seine Profile.
erhalten folgende Fassung:

| Aktuelle Ausgabe | Profile, die Sie ausführen können | Profile, die geschnitten werden |
|---|---|---|
| Zuhause | Home (Basic) | Pro, Bildung und Enterprise |
| Prod. | Home und Pro (bis fortgeschritten) | Bildung und Unternehmen |
| Bildung | Home, Pro und Bildung (bis zur Bildung) | Unternehmen |
| Unternehmen | Alle (bis zur Firma) | — |

Um zu überprüfen, ohne etwas zu ändern:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

Auf einem Home-, Pro- oder Education-Computer wird die Ausgabe 'EnterpriseReport' anzeigen: Nein
verfügbar in dieser Ausgabe von Windows ` y ` Tier 'cut at the top of
Profil.

---

## 2. Modulmatrix

Legende: ✅ angewendet oder überprüft wird; - Es wurde weggelassen.

| Modul | Zuhause | Prod. | Bildung | Unternehmen | Was macht sie? |
|---|:---:|:---:|:---:|:---:|---|
| **DNS / Tor** | ✅ | ✅ | ✅ | ✅ | AdGuard Home, Tor SOCKS5, DoH, DNSPort `.onion`, Filter, Cache, Anti-Escape-Firewall, Failsafe, Watch Dog, DoH Browser und `.env` ACL. |
| **Firewall Record** | — | ✅ | ✅ | ✅ | Es aktiviert die Registrierung von blockierten Paketen in Domain / Private / Public-Profilen. |
| **Registrierung DNS-Client** | — | ✅ | ✅ | ✅ | Es aktiviert den `Microsoft-Windows-DNS-Client/Operational`-Kanal für die Diagnose. |
| **verteidigt im** Audit | — | ✅ | ✅ | ✅ | ASR, Netzwerkschutz und kontrollierter Ordnerzugriff im ****-Auditmodus, ohne Anwendungen zu blockieren. |
| **App Control / WDAC** | — | ✅ | ✅ | ✅ | Überprüfen Sie aktive `.cip`-Richtlinien Ändern Sie sie nicht. |
| **BitLocker** | — | ✅ | ✅ | ✅ | Überprüfen Sie, ob der Chiffrierstatus BitLocker nicht aktiviert oder Schlüssel generiert. |
| **Hyper-V / Sandbox** | — | ✅ | ✅ | ✅ | Überprüfen Sie, ob die Eigenschaften verfügbar sind Legen Sie sie nicht auf. |
| **AppLocker** | — | — | ✅ | ✅ | Check service and policies blockiert keine Anwendungen. |
| **Creative Guard** | — | — | ✅ | ✅ | VBS / Crete Guard überprüfen Er ändert seinen Start nicht. |
| **Application Guard** | — | — | ✅ | ✅ | Überprüfen Sie, ob die Funktion installiert ist Schalten Sie sie nicht ein. |
| **Unternehmensbericht** | — | — | — | ✅ | Generiert `edition-hardening.report.json` mit allen Zuständen und Audit. |

### Warum Home die Module von Pro nicht trägt

Es ist keine künstliche Einschränkung: Windows Home enthält keinen Direktive-Editor
local (`gpedit.msc`), AppLocker, Creative Guard, BitLocker complete, Hyper-V
Oder Windows Sandbox. Sie akzeptiert auch nicht die Verteidigungsregeln von ASR mit dem gleichen
Dieses Pro / Enterprise. Der Kern der Festung hängt von nichts ab
Das, also funktioniert Home perfekt mit dem Basisprofil.

### Warum Pro keinen AppLocker und keinen Cretal Guard hat

Microsoft Reserve AppLocker und Creative Guard für **Education und Enterprise**.
Pro hat App Control / WDAC, BitLocker, Hyper-V, Sandbox und ASR / NP / CFA Regeln
Als audit, deshalb ist sein profil "fortgeschritten", nicht "unternehmen".

Controlled Folder Access existiert auch zu Hause, aber das Audit-Modul
Aktiviert von Pro, um das Grundprofil von Home nicht zu ändern. Nicht aktiviert
Blockiermodus ohne Probleme.

### Was wirklich gilt

- **Firewall Record**: ändert `LogBlocked` und maximale Loggröße. Beben
den oben genannten Wert für `-Undo` speichern.
- **Registrierung DNS Client**: Aktiviert einen Ereigniskanal. Er hält seinen Platz, wenn er
für `-Undo`.
- **Verteidigung im**-Audit: Wenn Defender aktiv ist, fügen Sie ASR-Regeln bei
`AuditMode`, aktivierter Netzwerkschutz im Audit-Modus (`2`) und kontrolliert
Ordnerzugriff im Audit-Modus (`2`). **No** setzt nichts in Block.
- * * AppLocker, App Control / WDAC, Creative Guard, BitLocker, Hyper-V, Sandbox und
Application Guard * *: Nur lesen. Er wurde gemeldet und sein status ist unverändert.
- **Enterprise Report**: JSON mit Profil, angewandte Module, Module
und Warnungen.

---

## 3. Was sich bei jedem Thema ändert

### Windows Home - Grundprofil

- Vollkern: Lokales DNS, Tor, DoH, `.onion`, Filter, Firewall, Fehler,
Watch Dog, DoH Browser und ACL Anmeldeinformationen.
- Keine Windows-Auditmodule.
- Das ist das beste Profil für Haushaltsgeräte: weniger Veränderungsbereich und
Gleiche DNS-Garantien.

### Windows Pro - Erweitertes Profil

- Die ganze Home-Sache.
- Firewall- und DNS-Clientregistrierung zur Diagnose von Blöcken.
- Unlocked Defence Audit (ASR / NP / CFA).
- Kontroll-App / WDAC, BitLocker und Hyper-V / Sandbox überprüft.

### Windows Education - Bildungsprofil

- Das ganze Pro-Ding.
- Checks von AppLocker, Creative Guard und Application Guard.
- Nützlich in Bildungsteams, in denen es bereits Durchsetzungsmaßnahmen gibt.

### Windows Enterprise - Unternehmensprofil

- Die ganze Erziehungssache.
- Konsolidierter Bericht `edition-hardening.report.json`.
- Es zeigt den Status von Advanced Audit und alle Fähigkeiten.
- Aktivieren Sie AppLocker / WDAC / Creative Guard nicht automatisch: Mit einem Unternehmen, das
Richtlinien müssen mit Intune / GPO bereitgestellt und früher getestet werden.

### Sonderausgaben

- **Pro für Workstations**: Die gleichen Fähigkeiten wie Pro für die Festung.
- **Pro Education**: Es wird als Pro behandelt. AppLocker / Creative Guard fehlen
garantiert.
- **Enterprise LTSC / IoT Enterprise**: Enterprise Profil einige Merkmale
Optional (Application Guard, Store) kann nicht installiert werden. Der Bericht
Reformen als `no encontrado`.
- **Windows Server**: wurde als Enterprise erkannt, aber das Projekt wurde angenommen
für Windows 10 / 11 Desktop. GoodbyeDPI und seine Module sind nicht garantiert
Schreibtisch.

---

## 4. Wie es angewendet und umgekehrt wird

Der Installer ruft automatisch auf:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

Um zu sehen, was ich tun würde, ohne etwas zu ändern:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

Wenn Sie es vorziehen, nur den Kern zu installieren und das native Härten nicht zu berühren, verwenden Sie
`install_fortress.ps1 -SkipEditionHardening`. Der einfache Installer funktioniert nicht durch
Fehler: Zu Hause gibt es keine zusätzlichen Module und bei Pro / Enterprise werden sie bei
Audit.

Um Herausforderungen an Firewall, DNS Client und Defend umzukehren:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

Der ursprüngliche Status wird gespeichert unter:

```text
C:\AdGuardHome\edition-hardening.state.json
```

Der maschinenlesbare Bericht wird gespeichert unter:

```text
C:\AdGuardHome\edition-hardening.report.json
```

`DESINSTALAR.cmd` führt auch das `-Undo` automatisch aus. Wenn einige Änderungen nicht
Es kann umgekehrt werden, bewahrt die Statusdatei zum Wiederholen und warnt.

---

## 5. Funktioniert alles für Ethernet?

**Ja.** Der Festungskern funktioniert sowohl mit Ethernet-Kabel als auch mit
WiFi. Keine Funktion abhängig vom Wireless Adapter:

| Komponente | Ethernet-Einheit |
|---|---|
| AdGuard Home | Hören Sie auf `127.0.0.1:53` und `::1:53` Es hängt nicht von der physischen Schnittstelle ab. |
| Tor SOCKS5 | Hören Sie bei `127.0.0.1:9050` Verkehr geht durch eine aktive Verbindung, sei es Ethernet oder WiFi. |
| Tor DNSPort | Hören Sie bei `127.0.0.1:5350` Solves `.onion` ohne Abhängigkeit von der Schnittstelle. |
| Firewall Anti-Escape | Es blockiert ausgehende Ports 53 / UDP, 53 / TCP, 853 / TCP und 5353 / UDP. gilt für alle Schnittstellen. |
| Failsafe | Konfigurieren Sie aktive physische Adapter einschließlich Ethernet. |
| Wachhund | Fügen Sie `Ethernet` in die lokale IP-Synchronisation ein, wenn der LAN-Dienst aktiviert ist. |
| GoodbyeDPI | Es arbeitet auf WinDivert-Ebene. unterscheidet Ethernet nicht von WiFi. |
| DoH Browser | Es ist eine Browser-Richtlinie. Das hängt nicht vom Netzwerk ab. |

### So konfigurieren Sie den Ethernet-Installer

1. Benannt mit `Get-NetAdapter` mit `Up`-Status.
2. Ausgenommen solche, die virtuell aussehen / Hyper-V.
3. Es stellt `127.0.0.1` als IPv4-DNS in jeden aktiven physischen Adapter.
4. Löschen Sie DNS-Cache.
5. Failsafe überprüft alle zwei Minuten und stellt `127.0.0.1` zurück, wenn DHCP oder
Ein VPN wurde transformiert.

Manuelle Kontrolle:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

Wenn der Ethernet-Adapter mit `127.0.0.1` angezeigt wird, geht das DNS durch
Festigkeit.

### Sonderfälle, die Sie kennen müssen

1. **Es gibt nur einen aktivierten virtuellen**-Adapter (Hyper-V, VPN, Docker, WSL): und
Installateur schließt virtuelle aus. Wenn es keinen physischen `Up`-Adapter gibt, tun wir dies nicht
DNS Konfiguration automatisch. Verbinden Sie das Kabel oder konfigurieren Sie das DNS von Hand.
2. **Ethernet mit Captive Portal oder 802.1X**: DNS kann bei `127.0.0.1` bleiben
bevor ich dich authentifiziere. Wenn das Portal nicht geladen wird, trennen und wieder verbinden
Failsecure stellt die Konfiguration wieder her. Sie können auch laufen
`COMPROBAR.cmd` für Status.
3. **IPv6**: Das Installationsprogramm richtet DNS IPv4 (`127.0.0.1`) ein. AdGuard hört auf
`::1`, aber Windows erhält `::1` nicht automatisch als DNS IPv6. Ein Netz
**IPv6 -nur** sollte von Hand hinzugefügt werden:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
In regulären Dual-Stop-Netzwerken funktioniert IPv4 und Firewall-Regeln blockieren
DNS IPv6 direkt, damit es kein Entkommen gibt.
4. **Router mit eigenem DNS**: Der Installer ändert den DNS * * von diesem
PC * *, nicht der Router. Andere LAN-Geräte werden weiterhin DNS verwenden
Der Router. Um das gesamte LAN zu schützen, sollte der Router auf AdGuard Home abzielen.
Das ist außerhalb dieses Repository.
5. **Mehrere Karten gleichzeitig** (Ethernet + WiFi): DNS ist überhaupt eingerichtet
Aktive Physiker. Kein Konflikt: Sie alle zeigen auf den gleichen lokalen AdGuard.
6. **VPN von Drittanbieter**: Failsafe wirkt auf physische Adapter. und
Virtuelle vpn-adapter sind out. Wenn VPN den DNS von
physischer Adapter und AdGuard reagiert, Failsafe kehrt zu `127.0.0.1` zurück
Denn Anti-Escape-Regeln blockieren das externe DNS. Wenn Sie möchten, dass VPN verwendet wird
AdGuard richtet auch das VPN-DNS auf `127.0.0.1` ein.

---

## 6. Schnelle Fragen

**Home verlieren Datenschutzfunktionen?** Nr. Verlieren Sie native Härtemodule
Windows, das Home nicht hat (AppLocker, Creative Guard, BitLocker, Hyper-V),
) erhält aber den gesamten DNS / Tor / Firewall / Fehler / Watchdog-Kern.

**Ist Enterprise sicherer für das Fort?** Hinzufügen von Audit und Sichtbarkeit,
Keine DNS Anonymität mehr. Die Anonymität hängt von Tor und der Konfiguration von
AdGuard, das ist in jeder Ausgabe gleich.

**Ist AppLocker bei Enterprise aktiviert?** Nein automatisch. Überprüfen Sie einfach seine
Status. Aktivieren Sie AppLocker ohne eine bewährte Richtlinie kann verhindern, dass sie Programme öffnen.

**Kann ich Ethernet und WiFi gleichzeitig verwenden?** Ja. Beide aktive physische Adapter
Zeigt auf `127.0.0.1` lokalen DNS-Datenverkehr kommt immer bei AdGuard.

**Ändert Watchdog die IP von `bind_hosts`, wenn sich das Netzwerk ändert?** Nur bei Hinzufügung
ein IP-LAN zu `bind_hosts` bei `AdGuardHome.yaml`. Standardmäßig hört das Template
nur bei Loopback und erfordert keine IP-Synchronisation.
