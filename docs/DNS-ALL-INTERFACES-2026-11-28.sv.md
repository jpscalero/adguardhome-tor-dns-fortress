# DNS på alla gränssnitt (IPv4 / IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**-datum:** 2026-11-28
**uppdaterar:** 2026-11-30
**Scope:** Windows 11, AdGuard Home + Tor + DoH / Tor bro

> **Aktuell status:** den här datorn har IPv6 inaktiverad av policy
> (`DisabledComponents=255`) och det finns inga IPv6-adresser i gränssnittet. För
> att den aktiva konfigurationen är IPv4 `127.0.0.1`; IPv6 instruktioner från
> Detta dokument gäller endast om IPv6-högen är aktiverad.

## Problemproblem

Fästningen satte bara IPv4 `127.0.0.1`. WIFI bevarade DNS från
router (`192.168.0.1`) och flera gränssnitt, inklusive virtuell WiFi,
Bluetooth, kopplade adaptrar och VirtualBox enda vandrarhem adapter,
De höll Ipv6 `fec0:0:0:ffff::1/2/3` DNS. Det lämnar ett sätt
En koppling kan lösa utanför AdGuard.

## Scope tillämpad

* Alla gränssnitt med minst ett
eller IPv6 ** adress, även om de är kopplade. Detta inkluderar:

- Ethernet och WiFi.
- Virtuella och dolda adaptrar, till exempel virtuella WiFi-gränssnitt.
- Bluetooth.
- Anslutna adaptrar med Link-lokal riktning.

Varje gränssnitt får:

- IPv4: `127.0.0.1` (alltid).
- IPv6: `::1` endast om IPv6-högen är aktiverad. med
`DisabledComponents=255` rör inte IPv6 eftersom det inte finns någon adress att använda.

Loopback pseudo-gränssnittet är uteslutet eftersom det inte är en nätverksproduktion. och
gränssnitt utan IP-adress (WAN Miniport, Teredo, etc.) är inte rörda.

## Förändringar

| Ficero | Förändring |
|---|---|
| `scripts/failsafe-dns.ps1` | Upprätthåller IPv4 på alla no-loopback-gränssnitt med IP och lägger till IPv6 `::1` om det är aktiverat inkluderar gratis Wi-Fi. |
| `scripts/install_fortress.ps1` | Applicera `127.0.0.1` och, om IPv6 är aktiverat, `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` tillämpar IPv4 och i förekommande fall IPv6 på IP-gränssnitt. |
| `scripts/test_fortress.ps1` | Test 17 kräver IPv4 `127.0.0.1` med IPv6 aktiverad kräver också `::1`, lyssna på `::1:53` och faktiskt konsultation. |

## Manuell tillämpning

På en konsol **hög**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

Failsafe ändrar bara DNS om AdGuard svarar. Om AdGuard inte svarar,
komma in i nödläge för att undvika att lämna utrustning utan ett nätverk.

## Verifiering

### 1. Interface konfiguration

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Förväntat resultat: Varje gränssnitt no-loopback med IP visar `127.0.0.1` för
IPv4 och, om IPv6 är aktiverat, `::1`. `192.168.0.1` och
`fec0:...` på ett IP-gränssnitt. På denna IPv6-dator är den inaktiverad också
Det krävs endast IPv4.

### 2. AdGuard lyssnar på IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

`127.0.0.1` ska visas och om IPv6 har aktiverats, så ska `::1`. Processen
Ägaren ska vara `AdGuardHome`.

### 3. Reagera samråd med båda protokollen

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

IPv4-konsultationen ska returnera ett svar utan att lämna utrustningen. och
IPv6-kontroll gäller endast om IPv6-högen är aktiverad.

### 4. Full Suite

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Kontrollera 17 bör visa IPv4 som rätt och om IPv6 är aktiverat,
`::1`:

```text
[17] DNS real de Windows apunta a la fortaleza en IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Testresultat

Kolla 2026-11-30: 6 gränssnitt no-loopback med IP-användning
`127.0.0.1` IPv6 är inaktiverad av politiken och det finns inga IPv6-adresser.
Teamet. Den kompletta sviten passerar 23/23 med check 17 anpassad till den
status.

## Begränsningar

- **Loopback:** är exkluderad från konfigurationen. Det är inte en exitväg.
- **gränssnitt utan IP:** kan inte röras eftersom de inte kan lösas.
- **VPN:** en VPN kan genomdriva sin egen DNS genom att ansluta. Om det gör det måste vi
granska dina inställningar eller lägga till en explicit uteslutning.
- **nödläge:** om AdGuard slutar svara, Failsecure sätter IPv4
offentligt för att hämta nätverket och avaktivera anti-flyktingregler. Det är ett sätt
Återhämtning, inte normal status.
- **IPv6-bara nätverk:** kräver IPv6 aktiverad och en tillgänglig IPv6 uppströms
Den nuvarande profilen använder DoH / Tor lokal eller Tor DNSPort-bron för IPv4.
- **IPv6 inaktiverad:** är inte konfigurerad `::1` eftersom det inte finns någon riktning
Användbara IPv6 Ingen flykt från det protokollet.

## Reversion

För att returnera adaptrarna till automatisk DNS:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

Sedan, om du ska behålla fästningen, applicera igen misslyckande och
Att regenerera integritets manifestet:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```
