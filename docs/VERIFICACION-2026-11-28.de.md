# Überwachung und Korrektur der Festung - 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

**Paketversion: `2.0.4`.**

## Ergebnis

Die komplette Suite wurde bei **23 / 23 fortgeschrittene**-Tests nach Korrektur abgeschlossen
Fehlgeschlagene ACL, Heartbeat, NetBIOS und robuste DNS-Tests.

- **Vorher:** 20 / 23.
- **nach:** 23 / 23.
- **DNS-System:** `127.0.0.1` (AdGuard Home).
- **Internet: Betrieb von** durch AdGuard / Tor `example.com` aufgelöst.
- **Services:** AdGuard Home, Tor SOCKS5 `9050`, DNS native to Tor `5350`,
DoH `5336` Brücke und aktiver Wachhund.
- **Manifest:** 38 Dateien, regeneriert und lesbar.
- **NetBIOS / SMBv1:** deaktiviert ein Reset bleibt offen für
NetBIOS Change bleibt voll wirksam.

> **Wichtiger DNS-Hinweis:** zu Beginn dieser Runde der Adapter
> Ethernet hatte bereits `127.0.0.1` als DNS. Er versuchte, zu DHCP zurückzukehren
> Respektieren Sie die Bedingung, DNS nicht manuell einzustellen, sondern Failsecure
> (`AdGuardHome_DNS_Failsafe`) erneut angewendet und darüber hinaus Regeln
> `AdGuard_Block_Outbound_DNS_UDP/TCP`-Blockport 53 für **beliebige**
> Programm. Mit DHCP blieb das System ohne Auflösung. mit `127.0.0.1`
> Werke. `127.0.0.1` wurde konserviert, um das Internet nicht zu zerstören. Er hat nicht verlassen a
> Neue Konfiguration: Es war der vorher existierende Zustand, den Failsecure hält.

## Basislinie

Erstdurchführung:

```text
[13] Heartbeat del watchdog reciente ... (20654s) FAILED
[21] Integridad de scripts y puertos sensibles ... Acceso denegado a
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... (pendiente: NetBIOS (1/2)) AVISO
20 de 23 pruebas superadas
```

Der Zugang wurde auch verweigert, als sie `edition-hardening.report.json` lesen und
`fortress.manifest.json` aus dem Benutzerkonto.

## Ursachen und Korrekturen

### 1. Alter Herzschlag (Test 13)

**Ursache: Der Wachhund von** wurde als `SYSTEM` geführt. AdGuards `permcheck`
Home entfernt den Eintrag von `SYSTEM` aus dem ACL-Verzeichnis nach dem Start, also
Dass der Prozess aufhörte, `watchdog.heartbeat` zu schreiben. Darüber hinaus ist die Aufgabe
`AdGuardHome_Fortress_Watchdog` wurde abgehalten.

**Berichtigung:**

- Watchdog und Guardian erneut mit `ARCKANGEL\jpsca` Konto mit
`LogonType = S4U` und `RunLevel = Highest`, nicht als `SYSTEM`.
- `watchdog.heartbeat` wurde Eigentum der Gruppe Administratoren und
vergebenes Schreiben an Administratoren und Lesen an Benutzer unter Beibehaltung
Schreiben Sie für SYSTEM.
- Reinitiated Watchdog Heartbeat wurde bei 10 s und dann 3 s in der endgültigen Suite überprüft.

### 2. Verweigerter Zugriff auf Manifest und Bericht (Test 21)

**Ursache:** Die JSON-Diagnose hatte eine ACL, die nicht das Lesen für
`BUILTIN\Usuarios` Die Suite läuft ohne Höhe.

**Berichtigung:**

- `takeown /A` und `icacls` mit Sids (`*S-1-5-32-545:R`),
`*S-1-5-32-544:F`, `*S-1-5-18:F` und `fortress.manifest.json`,
`edition-hardening.report.json`, `network-hardening.state.json` und
`watchdog.heartbeat`.
- Regrown mit `integrity-check.ps1 -Create` 38 Dateien.
- Das Manifest und der Bericht können ohne Erhöhung gelesen werden.

### 3. NetBIOS hervorragend (Test 22)

**Ursache:** hatte die Härtung nicht abschließen können, weil
`network-hardening.state.json` hatte kein Schreiben für Administratoren.

**Berichtigung:**

- Der Status ACL wurde korrigiert und ausgeführt
`harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` mit Exit 0.
- Passte LLMNR, WPAD, NetBIOS auf TCP / IP (1 Adapter) und SMBv1-Server.
- **Ohrringe:** Reboot mit NetBIOS und SMBv1 vollständig
Militärpersonal Der Status der Registrierung ist bereits richtig.

### 4. Fragile DNS-Tests (Tests 4, 5, 6 und 18)

**Ursache:** Die Suite verwendete `Resolve-DnsName -QuickTimeout` und
`nslookup -port`, sie sind in allen Windows-Versionen unzuverlässig und könnten
falsches Positiv oder Blockade geben.

**Berichtigung:**

- Die Prüfungen verwenden `Test-FortressDnsQuery` `fortress-health.ps1`:
tatsächliche DNS-Konsultation, explizites Timeout, expliziter Port und RCODE.
- Test 5 (`.onion`) und Test 6 (NXDOMAIN) verwenden die gleiche Sonde.
- Test 18 verwendet die Sonde gegen Port 5335 / 5336, ohne sich auf `nslookup` zu verlassen.
- Test 17 gibt **WARN** zurück, wenn DNS automatisch ist: Das ist die Aktivierung.
Endgültig ausstehend, kein Versagen der Festung. `127.0.0.1` gibt OK zurück.
- Überprüfung des falsch positiven Ergebnisses: Test 1 / 3 abgelehnte Bindungen außerhalb von Loopback
Test 2 muss `IsTor` mit 3 Wiederholungsversuchen und Timeout von 15 s bestätigen (erstmals)
Tor-Schaltung kann eine Weile dauern) Test 14 erfordert einen aktiven Failsafe Test 16
Benachrichtigung, wenn der Hash fehlt Test 19 warnt, wenn Watchdog / Wächter sind
Test 21 deaktiviert zeigt an, ob `integrity-check.ps1` bleibt.

### 5. Watchdog und Guardian als System

**Ursache:** AdGuard ACL entfernt SYSTEM The Guardian und Watchdog könnte
Die Erlaubnis zum Schreiben von Login / Heartbeat läuft aus.

**Berichtigung:**

- `watchdog.ps1` und `install_fortress.ps1` zeichnen Aufgaben mit Benutzern auf
aktuell (S4U, Höchst) wenn sie nicht als SYSTEM ausgeführt werden.
- Der Guardian bewahrt die Höhenlogik, zwingt SYSTEM jedoch nicht mehr in eine
regelmäßige Installation.
- Heartbeat wird am Anfang jedes Zyklus geschrieben Kein Schreibfehler
Stoppen Sie den Wachhund.

### 6. `repair-system.ps1` änderte DNS ohne Vorwarnung

**Ursache:**-Script angehängt `127.0.0.1` an alle IPv4-Adapter jedes Mal
Das war gelaufen. Deshalb blieb Ethernet manuell nach
Eine Wiederherstellung von DHCP.

**Berichtigung:**

- Neuer `-SetSystemDns`-Parameter. Ohne sie spielt das **-Skript das**-DNS nicht ab und verlässt
Eine Nachricht im Protokoll.
- Die endgültige Aktivierung sollte explizit sein:
`powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- Der Installateur stellt `127.0.0.1` als Teil der Installation fest. Das ist seine
Das erwartete Verhalten der Festung.

### 7. Automatisches DNS ist mit Anti-Escape-Regeln nicht möglich

**Nachweis:** nach `Set-DnsClientServerAddress -ResetServerAddresses`,
Die Schnittstelle blieb bei `192.168.0.1` und DHCP aktiviert, aber:

- `Resolve-DnsName example.com` verbrachte seine Wartezeit.
- `Resolve-DnsName example.com -Server 192.168.0.1` verbrachte auch seine Zeit.
- `Resolve-DnsName example.com -Server 9.9.9.9` verbrachte auch seine Zeit.
- `Resolve-DnsName example.com -Server 127.0.0.1` zurückgegeben
  `104.20.23.154`.
- Failsafes Protokoll bei 17: 40:
`Ethernet: DNS 192.168.0.1 ajeno; AdGuard responde, adoptando 127.0.0.1`.

Das `AdGuard_Block_Outbound_DNS_UDP` und
`AdGuard_Block_Outbound_DNS_TCP` haben `Program = Any`, `RemoteAddress = Any`
und `RemotePort = 53` Sie blockieren alle DNS außer dem Loopback, an dem AdGuard teilnimmt.
Deshalb ist der Funktionsstatus `127.0.0.1`. Der Failsafe
`AdGuardHome_DNS_Failsafe` (außer `AdGuardHome_Fortress_Failsafe`), das
Reapply alle paar Minuten.

**-Entscheidung:** deaktiviert diesen Failsafe- oder Open-Port 53 nicht ohne Überprüfung
Privatsphäre dies zu tun, würde das system ohne auflösung verlassen oder undicht werden lassen.

### 8. DHCP-Kontrolltest (17): 48

`test-dhcp-mode.ps1` wurde mit automatischer Restaurierung am `finally` betrieben:

- `AdGuardHome_DNS_Failsafe`, der Guardian und der Watchdog wurden angehalten.
- `AdGuard_Block_Outbound_DNS_UDP/TCP` wurde vorübergehend deaktiviert.
- Ethernet blieb bei DHCP mit DNS `192.168.0.1`.
- Roulters TCP 53 antwortete `True`, aber DNS-Konsultationen waren
**lehnte** (`REFUSED`) ab.
- Das System und HTTPS sind fehlgeschlagen. Das Skript stellte Regeln, Aufgaben und
`127.0.0.1` sofort.
- Der Benutzer hat den endgültigen Status `127.0.0.1` ausdrücklich genehmigt.

Schlussfolgerung: Der Router bietet kein verwendbares DNS an; DHCP kann nicht lösen bei
Dieses netzwerk, ohne den router zu ändern oder direkte öffentliche dns zuzulassen. Der Staat
`127.0.0.1` ist das zugelassene und einzige funktionale.

## Datenspeicheränderungen

| Ficero | Änderung |
|---|---|
| `scripts/test_fortress.ps1` | React DNS in 4 / 5 / 6 / 18 Tests Test 1 / 2 / 3 / 14 / 16 / 19 / 21 ohne falsch positive Ehrliche WRNA bei Test 17 |
| `scripts/watchdog.ps1` | Guardian mit S4U-Benutzer, wenn es nicht SYSTEM verifiziert vorhandenen Heartbeat |
| `scripts/install_fortress.ps1` | Copia `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` und `set-adguard-upstreams.js` Uhr mit Benutzer S4U |
| `scripts/repair-system.ps1` | Konsolidiert: ACL, Regeln eingehend 3000 / 9050, Aufgaben S4U, Härten, DNS und Mannigfaltigkeit. `-SetSystemDns` fixiert `127.0.0.1` Ohne das Flag berührt das DNS nicht |
| `scripts/test-dhcp-mode.ps1` | DHCP-Diagnose mit automatischer Wiederherstellung ist kein regelmäßiger Lauf |
| `docs/VERIFICACION-2026-11-28.md` | Dieses Dokument |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | Referenzen und Diagnosen |

Kopien im `C:\AdGuardHome`: `test_fortress.ps1`
`fortress-health.ps1`, `watchdog.ps1` und `repair-system.ps1`. Die Patches eines
Nur die Verwendung wurde eliminiert; DHCP-Diagnose lebt nur im Repository und nicht
Kopien zum Lauf.

## Endgültige Beweise

```text
[1] Puerto 53 UDP ... OK
[2] Túnel Tor SOCKS5 ... (Exit IP confirmada) OK
[3] DNS nativo de Tor ... OK
[4] Resolución DNS local ... (1892ms) OK
[5] Dominios .onion ... OK
[6] Bloqueo de telemetría ... OK
[7] GoodbyeDPI ... OK
[8] Centinela AI ... OK
[9] Decoy DNS ... OK
[10] Puerto 53 / ICS ... OK
[11] config\.env restringido ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe activo ... (activa: AdGuardHome_DNS_Failsafe) OK
[15] DoH del navegador ... OK
[16] Integridad del binario ... OK
[17] DNS real de Windows ... (Ethernet) OK
[18] Perfil DNS activo ... (puente DoH/Tor 127.0.0.1:5336) OK
[19] Watchdog y guardián ... OK
[20] Directorio protegido y recuperación ... OK
[21] Integridad de scripts y puertos ... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... OK
[23] Puente DoH/Tor ... (puente PID 15556) OK

TODAS LAS PRUEBAS SUPERADAS (23/23): FORTALEZA 100% ACTIVA
```

Die Suite gibt jetzt **Prüfung 0 nur noch zurück, wenn `$passed -eq $total`**. alle
`FAILED` oder `WARN` Produktion **EXIT 1**, so dass CI oder ein Skript nicht
spielen als Erfolg eine unvollständige Suite. `repair-system.ps1` kommt auch raus
mit **EXIT 1**, wenn AdGuard nach der Reparatur nicht löst.

Wiedergegebener Befehl:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Gespeichert am [test-final-20261128.txt](test-final-20261128.txt) und am
`C:\AdGuardHome\data\test-final-20261128.txt`.

## Limits und nächste Schritte

1. **Starten Sie Windows** neu, um NetBIOS / SMBv1 abzuschließen. Die Suite liest bereits
Rechtsstatus, aber der Adapter kann NetBIOS bis zum Neustart beibehalten.
2. **Führen Sie** `test-dhcp-mode.ps1` nicht aus, während Sie Folgendes verwenden: deaktiviert
Temporäre Anti-Escape-Regeln zur Messung von DHCP. Es ist auto-lt ist wiederhergestellt,
Aber das ist kein Produktionsskript. Das endgültige DNS wird bewusst festgelegt
mit `repair-system.ps1 -SetSystemDns`.
3. **Deaktivieren Sie `AdGuardHome_DNS_Failsafe`** nicht ohne einen alternativen Plan: Das ist seine
Das hält DNS bei `127.0.0.1`, während AdGuard antwortet.
4. **Log von AdGuard:** `C:\AdGuardHome\AdGuardHome.log` behält Inputs
alter und aktueller service schreibt dort nicht es hat keinen einfluss auf die suite. Wenn
Servicediagnose erfordern, `log.file`-Konfiguration überprüfen.
5. **GitHub:** veröffentlicht im `main` Zweig von
`github.com/jpscalero/adguardhome-tor-dns-fortress` mit dem
2.0.4. Kein Tag wurde automatisch erstellt oder freigegeben.

## Repository und Veröffentlichung

- Ruhestand: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
(`origin`, Zweigstelle `main`).
- Status: veröffentlicht in `main` mit der Verpflichtung von Version 2.0.4. umfasst
frühere Änderungen an der Festung, die am Baum anstanden.
- Kein Tag wurde automatisch erstellt oder freigegeben. GitHubs Release wird generiert mit
den Workflow `release.yml` beim Versand auf ein bestehendes Tag.

## Wie man umgekehrt

```powershell
# Revertir el hardening de red
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Volver a DHCP (solo si se acepta que el DNS automático puede no resolver)
# Diagnóstico DHCP (auto-restaura 127.0.0.1; no usar en producción)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restaurar el estado de la fortaleza desde el manifiesto
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Exportieren Sie vor dem Zurücksetzen eine Kopie von `AdGuardHome.yaml` und `config\.env`.
Das Manifest ersetzt kein Backup der Daten.
