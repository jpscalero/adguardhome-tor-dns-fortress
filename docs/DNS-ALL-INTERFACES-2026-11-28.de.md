# DNS an allen Schnittstellen (IPv4 / IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**Datum:** 2026-11-28
**Aktualisierung:** 2026-11-30
**Umfang:** Windows 11, AdGuard Home + Tor + DoH / Torbrücke

> **Aktueller Status:** Dieser Computer hat IPv6 durch Richtlinien deaktiviert
> (`DisabledComponents=255`) und es gibt keine IPv6-Adressen an den Schnittstellen. für
> dass die aktive Konfiguration IPv4 `127.0.0.1` ist; IPv6-Anweisungen von
> Dieses Dokument gilt nur, wenn der IPv6-Stack aktiviert ist.

## Problem

Die Festung setzte nur IPv4 `127.0.0.1`. Das WIFI bewahrte den DNS vor
Router (`192.168.0.1`) und mehrere Schnittstellen, einschließlich virtuellem WiFi,
Bluetooth, getrennte Adapter und der einzige Hosteladapter von VirtualBox,
Sie hielten das Ipv6 `fec0:0:0:ffff::1/2/3` DNS. Das hinterlässt einen Weg
Eine Verbindung könnte außerhalb von AdGuard gelöst werden.

## Angewandter Anwendungsbereich

* * alle Schnittstellen mit mindestens einer
oder IPv6 * * Adresse, auch wenn sie getrennt sind. Dazu gehören:

- Ethernet und WiFi.
- Virtuelle und versteckte Adapter, wie virtuelle WiFi-Schnittstellen.
- Bluetooth.
- Angeschlossene Adapter mit Link-lokaler Richtung.

Jede Schnittstelle erhält:

- IPv4: `127.0.0.1` (immer).
- IPv6: `::1` nur, wenn der IPv6-Stack aktiviert ist. mit
`DisabledComponents=255` berührt IPv6 nicht, da keine Adresse zu verwenden ist.

Die Loopback-Pseudo-Schnittstelle ist ausgeschlossen, da es sich nicht um einen Netzwerkausgang handelt. Die
Schnittstellen ohne IP-Adresse (WAN Miniport, Teredo, etc.) werden nicht berührt.

## Änderungen

| Ficero | Änderung |
|---|---|
| `scripts/failsafe-dns.ps1` | Unterhält IPv4 an allen No-Loopback-Schnittstellen mit IP und fügt IPv6 `::1` hinzu, wenn es aktiviert ist, enthält kostenloses WLAN. |
| `scripts/install_fortress.ps1` | `127.0.0.1` und, wenn IPv6 aktiviert ist, `::1` anwenden. |
| `scripts/repair-system.ps1` | `-SetSystemDns` wendet IPv4 und gegebenenfalls IPv6 auf IP-Schnittstellen an. |
| `scripts/test_fortress.ps1` | Test 17 erfordert IPv4 `127.0.0.1` mit IPv6 aktiviert erfordert auch `::1`, hören Sie `::1:53` und tatsächliche Beratung. |

## Manuelle Anwendung

Auf einer Konsole **high**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

Failsafe ändert DNS nur, wenn AdGuard antwortet. Wenn AdGuard nicht antwortet,
sich in den Notmodus zu begeben, um zu vermeiden, dass Geräte ohne Netzwerk bleiben.

## Überprüfung

### 1. Schnittstellenkonfiguration

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Voraussichtliches Ergebnis: Jedes Interface No-Loopback mit IP zeigt `127.0.0.1` für
IPv4 und, wenn IPv6 aktiviert ist, `::1`. `192.168.0.1` und
`fec0:...` an einer IP-Schnittstelle. Auf diesem IPv6-Computer ist es auch deaktiviert
Es wird nur IPv4 benötigt.

### 2. AdGuard hört auf IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

`127.0.0.1` sollte erscheinen und wenn IPv6 aktiviert wurde, sollte auch `::1` aktiviert werden. Der Prozess
Der Besitzer sollte `AdGuardHome` sein.

### 3. Reaktuelle Konsultation mit beiden Protokollen

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

Die IPv4-Konsultation sollte eine A-Antwort zurückgeben, ohne das Gerät zu verlassen. Die
Die IPv6-Prüfung gilt nur, wenn der IPv6-Stack aktiviert ist.

### 4. Full Suite

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Check 17 sollte IPv4 als rechts anzeigen und wenn IPv6 aktiviert ist,
Auch `::1`:

```text
[17] DNS real de Windows apunta a la fortaleza en IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Prüfergebnisse

Check 2026-11-30: die 6 Schnittstellen no-loopback mit IP-Nutzung
`127.0.0.1` IPv6 ist von der Politik deaktiviert und es gibt keine IPv6-Adressen
Das Team. Die komplette Suite geht 23 / 23 mit Scheck 17 darauf angepasst
Status.

## Grenzwerte

- **Loopback:** ist von der Konfiguration ausgeschlossen. Das ist keine Ausfahrtsroute.
- **Schnittstellen ohne IP:** kann nicht berührt werden, weil sie nicht gelöst werden können.
- **VPN:** ein VPN kann sein eigenes DNS durch Verbinden erzwingen. Wenn ja, müssen wir
Überprüfen Sie Ihre Einstellungen oder fügen Sie einen expliziten Ausschluss hinzu.
- **Notfallmodus:** wenn AdGuard aufhört zu reagieren, Failsecure setzt IPv4
öffentlich, um das Netzwerk abzurufen und Anti-Escape-Regeln zu deaktivieren. Das ist ein Weg
Erholung, nicht Normalzustand.
- **IPv6-only Netzwerke:** erfordern IPv6 aktiviert und eine zugängliche IPv6 Upstream
Das aktuelle Profil verwendet die lokale DoH / Tor oder die Tor DNSPort Bridge für IPv4.
- **IPv6 deaktiviert:** ist nicht konfiguriert `::1` Weil es keine Richtung gibt
verwendbares IPv6 Kein Entweichen aus diesem Protokoll.

## Reversion

Um die Adapter auf automatisches DNS zurückzugeben:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

Wenn Sie dann die Festung aufrechterhalten wollen, wenden Sie erneut das Failsafe an und
Um das Integritätsmanifest zu regenerieren:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```
