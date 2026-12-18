# DNS a tutte le interfacce (IPv4 / IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**Data:** 2026-11-28
**Aggiornamento:** 2026-11-30
**:** Windows 11, AdGuard Home + Tor + DoH / ponte Tor

> **Situazione attuale:** questo computer ha IPv6 disabilitato dalla politica
> (`DisabledComponents=255`) e non ci sono indirizzi IPv6 nelle interfacce. Per
> che la configurazione attiva sia IPv4 `127.0.0.1`; le istruzioni IPv6 di
> questo documento si applica solo se il stack IPv6 è abilitato.

## Problematiche

La fortezza imposta solo IPv4 `127.0.0.1`. Il WIFI ha conservato il DNS da
router (`192.168.0.1`) e diverse interfacce, tra cui WiFi virtuale,
Bluetooth, adattatori staccati e l'unico adattatore ostello di VirtualBox,
Hanno tenuto il DNS Ipv6 `fec0:0:0:ffff::1/2/3`. Questo lascia un modo
Una connessione potrebbe risolvere fuori AdGuard.

## Campo d'applicazione

* tutte le interfacce con almeno una
o indirizzo IPv6 * *, anche se sono scollegati. Questo include:

- Ethernet e WiFi.
- Adattatori virtuali e nascosti, come interfacce Wi-Fi virtuali.
- Bluetooth.
- Adattatori collegati con direzione Link-local.

Ogni interfaccia riceve:

- IPv4: `127.0.0.1` (sempre).
- IPv6: `::1` solo se la pila IPv6 è abilitata. con
`DisabledComponents=255` non tocca IPv6 perché non c'è indirizzo da usare.

Lo pseudo-interfaccia loopback è escluso perché non è un output di rete. The
interfacce senza un indirizzo IP (WAN Miniport, Teredo, ecc.) non sono toccati.

## Cambiamenti

| Ficero | Cambiamento |
|---|---|
| `scripts/failsafe-dns.ps1` | Mantiene IPv4 a tutte le interfacce no-loopback con IP e aggiunge IPv6 `::1` se abilitato include la connessione Wi-Fi gratuita. |
| `scripts/install_fortress.ps1` | Applicare `127.0.0.1` e, se IPv6 è abilitato, `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` applica IPv4 e, se del caso, IPv6 alle interfacce IP. |
| `scripts/test_fortress.ps1` | Test 17 richiede IPv4 `127.0.0.1` con IPv6 abilitato richiede anche `::1`, ascoltare `::1:53` e la consultazione effettiva. |

## Applicazione manuale

Su una console **alta**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

Failsafe cambia solo DNS se AdGuard risponde. Se AdGuard non risponde,
entrare in modalità di emergenza in modo da evitare di lasciare apparecchiature senza una rete.

## Verifica

### 1. Configurazione dell'interfaccia

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Risultato previsto: Ogni interfaccia no-loopback con display IP `127.0.0.1` per
IPv4 e, se IPv6 è abilitato, `::1`. `192.168.0.1` e
`fec0:...` in un'interfaccia IP. Su questo computer IPv6 è disabilitato anche
Che solo IPv4 è richiesto.

### 2. AdGuard ascolta IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

`127.0.0.1` dovrebbe apparire e se IPv6 è stato attivato, così dovrebbe `::1`. il processo
Il proprietario dovrebbe essere `AdGuardHome`.

### 3. Consultazione reattiva con entrambi i protocolli

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

La consultazione IPv4 dovrebbe restituire una risposta A senza lasciare l'apparecchiatura. The
Il controllo IPv6 si applica solo se il stack IPv6 è abilitato.

### 4. Suite completa

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Controllare 17 dovrebbe visualizzare IPv4 come diritto e se IPv6 è abilitato,
Anche `::1`:

```text
[17] DNS real de Windows apunta a la fortaleza en IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Risultati dei test

Check 2026-11-30: 6 interfacce no-loopback con uso IP
`127.0.0.1` IPv6 è disabilitato dalla politica e non ci sono indirizzi IPv6
La squadra. La suite completa passa 23 / 23 con assegno 17 adattato a quello
stato.

## Limiti

- **Loopback:** è escluso dalla configurazione. Non e' una via d'uscita.
- Interfaccia **senza IP:** non può essere toccato perché non possono essere risolti.
- VPN **:** una VPN può far rispettare il proprio DNS connettendosi. Se lo fa, dobbiamo
rivedere le impostazioni o aggiungere un'esclusione esplicita.
- Modalità di emergenza **:** se AdGuard smette di rispondere, Failsecure mette IPv4
pubblico per recuperare la rete e disattivare le regole anti-escape. Questo è un modo
recupero, non stato normale.
- Le reti IPv6 di **:** richiede abilitazione IPv6 e accesso a IPv6 a monte
Il profilo corrente utilizza il ponte DoH / Tor locale o Tor DNSPort per IPv4.
- **IPv6 disabilitato:** non è configurato `::1` perché non c'è direzione
utilizzabile IPv6 Nessuna fuga da quel protocollo.

## Restituzione

Per restituire gli adattatori al DNS automatico:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

Poi, se si vuole mantenere la fortezza, applicare nuovamente il failsafe e
Per rigenerare il manifesto di integrità:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```
