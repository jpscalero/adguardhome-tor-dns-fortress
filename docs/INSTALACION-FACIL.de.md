# 🟢 Kinderleichte Installation (Für Einsteiger — 3 Klicks)

[English](INSTALACION-FACIL.en.md) · [Español](INSTALACION-FACIL.md) · [Français](INSTALACION-FACIL.fr.md) · [Deutsch](INSTALACION-FACIL.de.md) · [Português](INSTALACION-FACIL.pt.md) · [Italiano](INSTALACION-FACIL.it.md) · [Polski](INSTALACION-FACIL.pl.md) · [Русский](INSTALACION-FACIL.ru.md) · [中文](INSTALACION-FACIL.zh.md) · [العربية](INSTALACION-FACIL.ar.md) · [Ελληνικά](INSTALACION-FACIL.el.md) · [Svenska](INSTALACION-FACIL.sv.md)

Diese Anleitung richtet sich an Personen, die **noch nie GitHub, PowerShell oder Tor verwendet** haben.
Sie müssen keinen einzigen Befehl eintippen und nicht programmieren können: einfach **herunterladen, entpacken und doppelklicken**.

> [!TIP]
> **Ultraschnelle 3-Klick-Zusammenfassung (v3.0.0):**
> 1. Laden Sie `fortress-v3.0.0.zip` unter [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) herunter (oder klicken Sie auf die grüne Schaltfläche **`Code` → `Download ZIP`**).
> 2. Rechtsklick auf die ZIP-Datei → **`Alle extrahieren...`** → **`Extrahieren`**.
> 3. Öffnen Sie den Ordner und **doppelklicken Sie auf `INSTALAR-TODO.cmd`** → bestätigen Sie die Windows-Meldung mit **`Ja`** und warten Sie, bis der Vorgang abgeschlossen ist.
>
> **Wie prüfe ich das Ergebnis?** Doppelklicken Sie auf `COMPROBAR.cmd` (es sollte `29/29 OK` erscheinen).  
> **Wie entferne ich alles wieder rückstandslos?** Doppelklicken Sie auf `DESINSTALAR.cmd` – Windows wird exakt in den vorherigen Zustand zurückversetzt.

> **Schnelle Einsteiger-FAQ:**
> - **Macht das Internet, YouTube oder Spiele langsamer?** Nein. Ihr normaler Webverkehr und Ihre Videos laufen NICHT über Tor, sondern nur DNS-Abfragen (die zudem im RAM-Cache mit **0 ms** zwischengespeichert werden).
> - **Ist es normal, dass Windows eine blaue Warnung „Der Computer wurde durch Windows geschützt“ anzeigt?** Ja, das passiert bei jedem kostenlosen GitHub-Projekt ohne kostenpflichtige kommerzielle Signatur. Klicken Sie auf **Weitere Informationen → Trotzdem ausführen**. Alle heruntergeladenen Programme werden automatisch per kryptografischem **SHA-256**-Fingerabdruck geprüft.
> - **Muss ich Snort oder die erweiterte KI Fortress XDR installieren?** Nein, beide sind **100 % optional**. Am Ende fragt der Installer, ob Sie Snort möchten; drücken Sie `N`, wenn Sie nur den grundlegenden DNS-Schutz wünschen.

> Laden Sie immer die Dateien aus diesem offiziellen Repository oder von
> offizielle Seiten von AdGuard, Tor und GoodbyeDPI unten aufgeführt. Nicht verwenden
> Kopien von Dritten.

> Wenn Sie bereits wissen, wie Sie Windows verwalten, verwenden Sie den technischen Abschnitt von
> [Readme](../README.de.md). Diese Anleitung macht dasselbe, erklärt aber jeden Klick.

> **Windows Home, Pro, Education oder Enterprise:** haben Sie nichts zu wählen. Die
> Installer erkennt Ihre Bearbeitung und Anwendung eines geeigneten Profils. Heimaufenthalte
> und Enterprise fügt weitere Prüfungen hinzu, aber der DNS / Tor-Kern ist
> das gleiche. Es funktioniert auch mit **Wi-Fi oder** Ethernet-Kabel. Einzelheiten
> [EDICIONES-WINDOWS.md](EDICIONES-WINDOWS.de.md).

---

## Was werden Sie installieren

| Tagesordnung | Was ist sein Nutzen? | Obligatorisch? |
|---|---|---|
| **AdGuard Home**Z | Es filtert Werbung, Malware und Telemetrie vom gesamten Computer. Es ist das Zentrum der Festung. | Ja |
| **Tor** | Lässt DNS-Abfragen mit drei verschlüsselten Servern erscheinen, sodass Ihr Betreiber nicht sieht, für welche Domains Sie sich bewerben. | Ja |
| **GoodbyeDPI**Z | Es hilft, dass Ihr Betreiber Verkehrsinspektionsseiten (DPI) nicht blockiert. | Empfohlen |
| **Node.js portable** | Es füttert den Senry, der verdächtige Domains erkennt, und den Duett-Traffic-Generator. | Empfohlen |

**Wichtiges:**diese Festung schützt**DNS Konsultationen** (die ")
Und nicht all dein Browsing. Ihr regelmäßiger Web-Traffic und
Videos gehen nicht durch tor. Was sie bekommen, ist, dass ihr betreiber nicht sieht, was.
Domains lösen und dass Werbung und Malware zuvor blockiert werden
verbinden.

---

## Bevor wir anfangen

Sie benötigen:

- Ein PC mit **Windows 10 oder 11 64-Bit**.
- Ein Windows-Konto mit Genehmigung des **-Administrators**.
- **Internetverbindung** (zum Herunterladen von Programmen).
- Zwischen **20 und 40 Minuten**.
- Das Passwort Ihres Windows-Benutzers, wenn Windows es durch Hochladen wünscht
Genehmigungen.

Setzen Sie ihn nicht in ein von Ihrem Unternehmen kontrolliertes Arbeitsteam: Politik
Unternehmen können DNS-Änderungen blockieren. Es ist nicht kompatibel mit
**mobiler Zugangspunkt** Windows (der Installer deaktiviert `SharedAccess`)
. USB-Tipping funktioniert.

---

## Installation in einem Schritt (empfohlen)

1. Laden Sie dieses Repository herunter und entpacken Sie es (zum Beispiel)
`C:\fortaleza`.
2. Doppelklick **`INSTALAR-TODO.cmd`**.
3. Akzeptieren Sie den Hinweis von Windows.
4. Warten Sie. Am Ende wird `C:\AdGuardHome\PANEL-CREDENCIALES.txt` geöffnet, um die
Benutzer und Panel-Passwort.

`INSTALAR-TODO.cmd` Download nur von offiziellen Seiten:

| Tagesordnung | Was macht der Installateur |
|---|---|
| AdGuard Home | Laden, dekomprimieren und erstellen Sie Ihren Benutzer, ohne Ihren Browser zu öffnen |
| Tor | Download und verlassen Sie das Expert Bundle bei `C:\Tor` |
| GoodbyeDPI | Download und lassen Sie es bei `C:\GoodbyeDPI` (empfohlen) |
| Node.js portabel | Installieren Sie sie in `C:\AdGuardHome` (optional) |

Dann wenden Sie die Festung an, installieren Sie die Dienste und überprüfen Sie das Ergebnis.
Am Ende fragen Sie, ob Sie **Snort** wollen (optional). Wenn du nein sagst, weiß ich es nicht.
Installieren Sie alles über Snort.

Das Passwort des Panels bleibt bei `C:\AdGuardHome\PANEL-CREDENCIALES.txt` und
`config\.env`. **ist nicht in den Installationsprotokollen geschrieben.** Keine Notwendigkeit
Verwendung von `C:\fortaleza`: Der Installer funktioniert von jedem Ordner aus.

## Handbuchprüfung in 6 Schritten (fortgeschritten)

1. Laden Sie dieses Repository herunter und dekomprimieren Sie es in `C:\fortaleza`.
2. Installieren Sie AdGuard Home und erstellen Sie Ihren Benutzer in Ihrem Assistenten.
3. Unkomprimieren Sie Tor bei `C:\Tor`.
4. Unkomprimieren Sie GoodbyeDPI bei `C:\GoodbyeDPI` (empfohlen).
5. Doppelklicken Sie auf `INSTALAR.cmd` und warten Sie.
6. Überprüfen Sie, ob alles grün ist mit `COMPROBAR.cmd`.

---

## Schritt 1 - Laden Sie das Repository herunter (ohne Git)

1. Öffnen Sie diese Adresse für Ihren Browser:
<https://github.com/jpscalero/adguardhome-tor-dns-fortress>
2. Drücken Sie die grüne Taste **`Code`**und wählen Sie**`Download ZIP`**.
3. Öffnen Sie Ihren Ordner **lädt**. Sehen Sie eine Datei namens
`adguardhome-tor-dns-fortress-main.zip`.
4. Rechtsklicken und wählen Sie **Um alles zu extrahieren...**. Unter Windows 11 kann
be inside **Weitere** Optionen anzeigen.
5. Löschen Sie in dem Fenster, das erscheint, den Pfad, der genau schreibt und schreibt:

   ```text
   C:\fortaleza
   ```

6. Press **Extract**.
7. Öffnen Sie `C:\fortaleza` und überprüfen Sie, ob sich im Inneren `INSTALAR.cmd` befindet,
`COMPROBAR.cmd` und der `scripts` Ordner.

> Wenn Sie innerhalb von `C:\fortaleza` einen anderen Ordner namens
> `adguardhome-tor-dns-fortress-main`, geh hinein und bewege * * alle seine
> Inhalt * * ein Up-Level, so dass `C:\fortaleza\INSTALAR.cmd` existiert.
> Der Installateur benötigt genau diesen Pfad.

Kein GitHub-Konto oder installieren Sie etwas mehr für diesen Schritt.

---

## Schritt 2 - Installieren Sie AdGuard Home und erstellen Sie Ihren Benutzer

AdGuard Home ist das Programm, das DNS filtert. Wir setzen sie zuerst, weil ihre
Wizard erstellt das Panel-Passwort The Fort's Installer
Wiederverwendung.

> Wenn Sie es nicht von Hand herunterladen möchten, kann `INSTALAR.cmd` auch herunterladen oder
> Update `AdGuardHome.exe` (`v1.0.2`, geprüft von SHA-256) automatisch
> bei `C:\AdGuardHome` und lassen Sie wissen, wie Sie Ihren Assistenten öffnen können.

1. <https://github.com/AdguardTeam/AdGuardHome/releases/latest> öffnen.
2. Laden Sie im Abschnitt **Assets** die Datei herunter
**`AdGuardHome_windows_amd64.zip`** (64 Bit).
3. Öffnen Sie den Download-Ordner, klicken Sie mit der rechten Maustaste auf den ZIP und wählen Sie
**Extrahieren Sie alles...**.
4. Er schreibt als sein Ziel:

   ```text
   C:\AdGuardHome
   ```

5. Press **Extract**. Prüfen Sie, ob das stimmt.
`C:\AdGuardHome\AdGuardHome.exe`.
6. **rechts klicken Sie auf** in `AdGuardHome.exe` und wählen
**Führen Sie als**-Manager.
7. Wenn der blaue Hinweis **erscheint "Windows hat Ihren PC geschützt"**, drücken Sie
**Weitere Informationen → Laufen Sie jedoch**. Das ist normal bei Programmen.
Entladen von GitHub ohne kommerzielle Signatur.
8. Ein schwarzes Fenster öffnet sich und innerhalb weniger Sekunden wird Ihr Browser
`http://127.0.0.1:3000`. Wenn es sich nicht selbst öffnet, schreiben Sie diese Adresse an der
Browser.
9. Füllen Sie einen Assistenten aus:
   - Es erstellt einen **-Benutzer** (z.B. `admin`.
   - Erstellen Sie ein **-Passwort**und**melden Sie sich für** an. Du wirst sie doppelt so sehr brauchen.
   - Lassen Sie die Optionen, die standardmäßig kommen.
   - Wenn Sie nach dem DNS-Port fragen und sagen, dass 53 beschäftigt ist, wählen Sie
**5353** und weiter. Der Installateur repariert sie später.
10. Am Ende sehen Sie das AdGuard Home Panel. **Schließen Sie das schwarze Fenster**
(Programm, aber nicht Browser) mit `Ctrl+C` oder mit `X`. Ja.
Fragen Sie, ob Sie die Arbeit per Batch beenden möchten, sagen Sie ja.
11. Überprüfen Sie, ob die Datei erstellt wurde
`C:\AdGuardHome\AdGuardHome.yaml`. Wenn es nicht existiert, wiederholen Sie seinen Assistenten.

> **Installieren Sie AdGuard Home derzeit nicht als Dienst. Das ist es, was** vorhat.
> `INSTALAR.cmd` am Ende, wenn die Konfiguration fertig ist.

---

## Schritt 3 - Unkomprimieren Sie Tor bei `C:\Tor`

1. <https://www.torproject.org/download/tor/> öffnen.
2. Laden Sie im **Expert Bundy**Abschnitt die**Windows** Version herunter. Nein
Laden Sie den Tor Browser herunter: Für diesen Leitfaden benötigen Sie das *Expert Bundle*, das
Einschließlich `tor.exe`.
3. Entpacken Sie den ZIP.
4. Erstellen Sie den `C:\Tor`-Ordner und verschieben Sie die Inhalte dort so, dass sie vorhanden sind
genau:

   ```text
   C:\Tor\tor.exe
   ```

Wenn der ZIP einen Unterordner mit einem langen Namen erstellt, gehen Sie in und bewegen Sie sich
**alle** bis `C:\Tor`.

Sie müssen `tor.exe` nicht von Hand ausführen: Der Installateur registriert sich als
Service und rip it out.

---

## Schritt 4 - GoodbyeDPI (empfohlen, nicht erforderlich)

GoodbyeDPI verhindert, dass einige Betreiber DPI-Seiten blockieren. Wenn Ihre Verbindung
Es funktioniert gut und nicht zensiert werden, können Sie diesen Schritt verpassen. DNS und Tor
Sie werden genauso funktionieren, aber die letzte Überprüfung zeigt ein `FAILED` in Abschnitt 7.
Es wird erwartet und hat keinen Einfluss auf die Privatsphäre von DNS.

1. <https://github.com/ValdikSS/GoodbyeDPI/releases/latest> öffnen.
2. Laden Sie die `.zip`-Datei aus dem Release herunter (kein Quellcode).
3. Entpacken Sie den Inhalt in:

   ```text
   C:\GoodbyeDPI
   ```

4. Überprüfen Sie, dass im Inneren sind `goodbyedpi.exe` und einige Datei namens
`service_install....cmd`.
5. Einige Antivirenmarken GoodbyeDPI oder seinen `WinDivert`-Treiber als Verdächtigen.
Das ist ein Fake-Positiv, das für seine Art von Technik bekannt ist. Wenn Ihr Antivirus
Es blockiert ihn, Sie können diesen Schritt auslassen.
6. Wenn Sie Anti-Hitze spielen (Valor / Vanguard, Easy AntiCheat),
BattlEye), GoodbyeDPI kann stören. So finden Sie es: DNS und Tor
Schützen Sie sich selbst.

---

## Schritt 5 - Führen Sie den Installer aus

1. `C:\fortaleza` öffnen.
2. Do **Doppelklick**in**`INSTALAR.cmd`**.
3. Wenn Windows zeigt **"Windows Ihren PC geschützt"**, drücken Sie
**Weitere Informationen → Laufen Sie jedoch**. Die Mitteilung erscheint nach
**Benutzerkontosteuerung**:**Si** drücken. Wenn die Nachricht nicht erscheint,
Klicken Sie mit der rechten Maustaste auf `INSTALAR.cmd` und wählen Sie **als**-Manager aus.
4. Ein blaues Fenster öffnet sich. Das ist etwas über:

   ```text
   [1/5] Preparando el usuario y la contrasena del panel...
   [*] Leyendo el usuario creado por AdGuard Home...
   Escribe la contrasena del panel para 'admin':
   ```

5. Schreiben Sie * * das gleiche Passwort, das Sie bei AdGuards Assistent erstellt haben
Home * * und drücken Sie `Enter`. Er muss zweimal fragen, um Fehler zu vermeiden. während
Schreibe und du wirst nichts auf dem Bildschirm haben: So kann man sie schützen.
Passwörter. Wenn `config\.env` bereits existiert, wird sie nie wieder fragen.
6. Der Installateur übernimmt nur den Rest:
   - AdGuard Home (`v1.0.2`, geprüft durch SHA-256) herunterzuladen oder zu aktualisieren, wenn es fehlt oder derzeit veraltet ist;
   - Kopieren Ihres Benutzers in die gepanzerte Konfiguration;
   - Erstellen Sie `config\.env` mit Ihren Anmeldeinformationen
   - Download Node portable, wenn Sie fehlen
   - Neutralisiert die Entführung von Port 53
   - Konfigurieren Sie das DNS des Geräts zu `127.0.0.1`
   - erstellt Anti-Escape-Firewall-Regeln;
   - Aufzeichnung von Watchdog, Failsecure, Analyzer und verifizierter Rotation (Opt-in);
   - Sicheres `ControlPort 9051` bei Tor für Brückendiagnosen
   - fügt die fehlenden Opt-in 2.1.0-Schlüssel zu `config\.env` hinzu, ohne Ihre Anmeldeinformationen zu berühren.
   - Installieren und starten Sie die Dienste von AdGuard Home und Tor.
   - Abschlussprüfung durchführen (28 Punkte).

7. Am Ende wird das AdGuard Home Panel im Browser geöffnet. Geben Sie mit
Der Benutzer und das Passwort, das Sie erstellt haben.

Das erste Mal kann mehrere Minuten dauern, da AdGuard die Listen herunterlädt
Um durch Tor zu blockieren. Es ist normal, dass die letzte Überprüfung zu spät ist oder dass
Einige Punkte gehen in gelb / rot aus: Zwei Minuten warten und laufen
`COMPROBAR.cmd`.

### Was jedes Ergebnis bedeutet

- **`OK` Grün**: Dieser Punkt funktioniert.
- **`AVISO` in gelbem**: ein optionales Modul ist nicht aktiv (z. B.
Sentinel, wenn Sie Node nicht installiert haben. DNS bleibt geschützt.
- **`FAILED` in Rot**: Das ist ein schlechter Punkt. Schauen Sie sich die Sektion an.
[Wenn etwas fehlschlägt](#wenn-etwas-nicht-stimmt).

---

## Schritt 6 - Überprüfen Sie, wann immer Sie möchten

1. `C:\fortaleza` öffnen.
2. Doppelklick **`COMPROBAR.cmd`**.
3. Akzeptieren Sie die Benachrichtigung eines Administrators.
4. Am Ende haben Sie einen Überblick:

   ```text
   ✅ TODAS LAS PRUEBAS SUPERADAS (27/27): FORTALEZA 100% ACTIVA
   ```

oder

   ```text
   ✅ NÚCLEO CRÍTICO PROTEGIDO (25/27 servicios OK, 2 avisos...)
   ```

Der zweite Satz ist kein Fehler: bedeutet, dass DNS und Tor funktionieren und dass
Nur ein optionales Modul.

### Schnelle manuelle Kontrollen

Öffnen Sie das Panel bei <http://127.0.0.1:3000>.  Filter sollten auf
Aktive Listen. Bei **→ DNS** Konfiguration sollte der Modus `parallel` und
Upstream sollte mit `https://` beginnen.

Wenn Sie den Block in Aktion sehen möchten, öffnen Sie eine Konsole und führen Sie aus:

```powershell
nslookup doubleclick.net 127.0.0.1
```

Die Antwort sollte `0.0.0.0` oder ein nicht vorhandener Domänenfehler sein. Wenn du zurückkommst
Eine öffentliche IP, die Listen müssen noch geladen werden oder AdGuard verwendet die
Das ist richtig.

---

## Wenn etwas nicht stimmt

### "Windows hat Ihren PC geschützt" oder "Windows hat diese App blockiert"

Drücken Sie **Weitere Informationen → Führen Sie jedoch** aus. Es passiert, weil
Dateien werden von GitHub heruntergeladen und haben kein kommerzielles Zahlungszeichen.

### "Kann die Datei nicht laden..." weil die Ausführung von Skripten deaktiviert ist

Führen Sie `.ps1` nicht durch Doppelklick aus. Verwenden Sie immer `INSTALAR.cmd`,
`COMPROBAR.cmd` oder `DESINSTALAR.cmd`: Sie führen die Politik der
ohne Änderung der Systemkonfiguration laufen.

### Der Installateur sagt, wir vermissen `C:\AdGuardHome\AdGuardHome.yaml`

Sie haben den Assistenten von AdGuard Home noch nicht abgeschlossen. Zurück zu
[Schritt 2](#schritt-2---installieren-sie-adguard-home-und-erstellen-sie-ihren-benutzer), Benutzer erstellen und
Schließen Sie das schwarze Fenster. Er wiederholte dann `INSTALAR.cmd`.

### "Port 53 ist beschäftigt" oder AdGuard startet nicht

Windows `SharedAccess` (ICS) Reserven Port 53. `INSTALAR.cmd` Lod
aber wenn etwas es reaktiviert (ein Update, ein Access Point)
mobile), `INSTALAR.cmd` erneut ausführen. Es ist sicher, das noch einmal zu sagen.

### Ich habe das Internet nach der Installation ausgegangen

1. Warten Sie 30 Sekunden: Die Dienste können beginnen.
2. Führen Sie `COMPROBAR.cmd` aus und sehen Sie, ob AdGuard Home und Tor grün sind.
3. Wenn es immer noch fehlt, öffnen Sie `C:\fortaleza` und führen Sie diesen Befehl an einer
PowerShell **Konsole als** Manager:

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\failsafe-dns.ps1 -Restore
   ```

Das gibt das DNS automatisch zurück und deaktiviert die Anti-Escape-Regeln. Das ist die
Sicherheitsnetz: Löschen Sie nichts.

### Das Panel wird nicht bei `http://127.0.0.1:3000` geöffnet

Öffnen Sie eine PowerShell **-Konsole als**-Manager und Check-Service:

```powershell
Get-Service AdGuardHome
Start-Service AdGuardHome
```

Wenn kein Dienst existiert, führen Sie `INSTALAR.cmd` erneut aus.

### Der Sentinel geht bei AVISO aus und das Panel funktioniert

Höchstwahrscheinlich stimmt das bei `config\.env` gespeicherte Passwort nicht überein
Das Panel. Öffnen Sie `C:\AdGuardHome\config\.env` mit  Notizblock,
Behebt und hält die `ADGUARD_PASSWORD=`-Linie. Setzen Sie dann das Gerät auf
Dass der Watchdog den Sentinel mit dem richtigen Passwort startet.

### GoodbyeDPI ist nicht installiert oder das Antivirus blockiert es

Es ist optional. Sie können es weglassen: DNS und Tor werden weiterhin funktionieren. Wenn
Häkchen Punkt 7 in Rot, erwartet.

### Der mobile Access Point von Windows funktioniert nicht mehr

Es ist ein bekanntes Ergebnis der Deaktivierung von `SharedAccess`. USB-Tipping
Das ist gut. Wenn Sie einen mobilen Access Point benötigen, laufen
`DESINSTALAR.cmd` und Re-Aktivierung des Dienstes mit:

```powershell
Set-Service SharedAccess -StartupType Manual
Start-Service SharedAccess
```

### Ich will zurück.

1. `C:\fortaleza` öffnen.
2. Doppelklick **`DESINSTALAR.cmd`**.
3. Akzeptieren Sie die Benachrichtigung eines Administrators und bestätigen Sie.

Rückgängige Aufgaben, Firewall-Regeln, DNS und Richtlinien
Browser. **Deinstallieren Sie nicht** AdGuard Home Tor ni GoodbyeDPI und bewahren Sie Ihre
Daten und Aufzeichnungen. Wenn Sie sie ebenfalls löschen möchten, führen Sie von PowerShell **als**-Manager aus:

```powershell
powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\uninstall_fortress.ps1 -RemoveData
```

---

## FAQ

### Bekommt das meine ganze Navigation durch Tor?

Nein. Tor wird für DNS und für AdGuard verwendet, um ihre Listen herunterzuladen
von der Blockade. Ihr Browser verbindet sich weiterhin direkt mit den Websites. bis
Tor brauchen sie tor browser, das ist ein anderes programm.

### Warum dauert die erste Seite eine Weile länger?

Jedes Büro, das kein Cache ist, kreuzt drei Tor-Sprüche (zwischen 200 und 800)
. Dann antwortete der Cache von AdGuard mit 0 mehr für Domains
gemeinsam.

### Kann ich mobiles oder Smart TV mit diesem Schutz verwenden?

Ja, aber dieser Leitfaden richtet nur die Ausrüstung ein, die eingerichtet wurde. Für das gesamte Netz
Das DNS sollte bei lokaler IP geöffnet und die DHCP des Routers geändert werden. Das ist ein Schritt.
Fortgeschritten und bleibt aus diesem Leitfaden.

### Was ist `config\.env` und warum sollte ich es nicht teilen?

Das ist die Datei, in der Sie das Passwort aus dem Panel speichern und wenn Sie es einrichten,
Zwillinge Schlüssel. Jeder, der es liest, kann Ihr DNS kontrollieren. Der Installateur
Nehmen Sie generische Genehmigungen heraus, aber legen Sie sie nicht GitHub vor und schlagen Sie sie in einem Chat.

### Welche Art von IA wird eingeführt?

In einer neuen Installation verwendet der einfache Installer `AI_MODE=off`: Sentinel
wendet nur lokale Regeln an und **sendet keine Domain an** Internet. Das ist richtig.
Du hattest ein `config\.env`, dein Weg bleibt. Wenn Sie eine IA-Analyse haben, bearbeiten
`C:\AdGuardHome\config\.env` und wählen Sie `aggregate` (nur ein Salz-Hash geht aus) oder
`full` (vollständige Domäne nur zur Reinigung). Setzen Sie dann das Gerät zurück:
Der Watchdog startet den Sentinel nur, indem er Windows startet.

### Kann ich das Repository aktualisieren, ohne die Konfiguration zu verlieren?

Ja. Laden Sie das neue ZIP herunter, entpacken Sie es in einen anderen Ordner und kopieren Sie nur die
Repository-Dateien, die Sie aktualisieren möchten (`scripts`, `launchers`,
`docs`. Kopiere nicht über `C:\AdGuardHome\AdGuardHome.yaml` oder
`C:\AdGuardHome\config\.env`: Das sind Ihre Informationen und Anmeldeinformationen. Später
Reformen `INSTALAR.cmd` behält wieder, was bereits existiert.

---

## Dateien, die den Installer erstellen

| Route | Was ist das? |
|---|---|
| `C:\AdGuardHome\AdGuardHome.yaml` | AdGuard Home gepanzerte Konfiguration. |
| `C:\AdGuardHome\config\.env` | Panel Credentials und Sentinel Mode. |
| `C:\AdGuardHome\AdGuardHome.yaml.bak-...` | Backup Ihrer vorherigen Konfiguration. |
| `C:\AdGuardHome\watchdog.heartbeat` | Das Lebenszeichen des Wachhundes. |
| `C:\AdGuardHome\failsafe.log` | DNS Security Network Record. |
| `C:\AdGuardHome\logs\` | Die Sentinel- und Decoy-Aufzeichnungen. |

Löschen Sie `config\.env` und `AdGuardHome.yaml` nicht, wenn Sie die
Installation.

---

## Fakultativer Umschlag: Snort 2.9.x IDs unter Windows 11

Wenn Sie auch passive Netzwerküberwachung (Nmap-Scans, SSH, RDP, DNS / DoT, WPAD, mDNS / LLMNR) mit Tors `ntfy`-Warnungen wünschen:

1. Installieren Sie **Npcap** (mit *Loopback Support*) und **Snort 2.9.x Win64** bei `C:\Snort`.
2. Er läuft als Administrator:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Überprüfen Sie alles mit Doppelklick **`COMPROBAR_SNORT.cmd`**. Um nur Snort zu entfernen, ohne AdGuard / Tor / GoodbyeDPI zu berühren, führen Sie `revert_snort.ps1` ([SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.de.md)) aus.
