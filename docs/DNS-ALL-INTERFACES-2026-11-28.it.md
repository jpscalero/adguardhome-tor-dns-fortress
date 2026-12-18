# DNS su tutte le interfacce (IPv4/IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**Data:** 2026-11-28
**Aggiornamento:** 2026-11-30
**Ambito:** Windows 11, AdGuard Home + Tor + bridge DoH/Tor

> **Stato attuale:** questa macchina ha IPv6 disabilitato per criterio
> (`DisabledComponents=255`) e non ci sono indirizzi IPv6 sulle interfacce.
> Per questo la configurazione attiva è IPv4 `127.0.0.1`; le istruzioni IPv6
> in questo documento si applicano solo se lo stack IPv6 è abilitato.

## Problema

La fortezza fissava solo IPv4 `127.0.0.1`. Il Wi-Fi manteneva il DNS del router
(`192.168.0.1`) e diverse interfacce, tra cui Wi-Fi virtuale, Bluetooth,
adattatori disconnessi e l'adattatore host-only di VirtualBox, mantenevano i server
DNS IPv6 `fec0:0:0:ffff::1/2/3`. Questo lasciava un percorso attraverso cui una
connessione poteva risolvere al di fuori di AdGuard.

## Ambito applicato

**Ogni interfaccia non-loopback con almeno un indirizzo IPv4 o IPv6** viene
configurata, anche se disconnessa. Questo include:

- Ethernet e Wi-Fi.
- Adattatori virtuali e nascosti, come le interfacce Wi-Fi virtuali.
- Bluetooth.
- Adattatori disconnessi con un indirizzo link-local.

Ogni interfaccia riceve:

- IPv4: `127.0.0.1` (sempre).
- IPv6: `::1` solo se lo stack IPv6 è abilitato. Con `DisabledComponents=255`
  IPv6 viene lasciato invariato perché non c'è alcun indirizzo utilizzabile.

La pseudo-interfaccia di loopback è esclusa perché non è un'uscita di rete.
Le interfacce prive di indirizzo IP (WAN Miniport, Teredo, ecc.) non vengono toccate.

## Modifiche

| File | Modifica |
|---|---|
| `scripts/failsafe-dns.ps1` | Mantiene IPv4 su ogni interfaccia non-loopback con un IP e aggiunge IPv6 `::1` se abilitato; include il Wi-Fi disconnesso. |
| `scripts/install_fortress.ps1` | Applica `127.0.0.1` e, se IPv6 è abilitato, `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` applica IPv4 e, ove applicabile, IPv6 alle interfacce con un IP. |
| `scripts/test_fortress.ps1` | Il controllo 17 richiede IPv4 `127.0.0.1`; con IPv6 abilitato richiede anche `::1`, l'ascolto su `::1:53` e una query reale. |

## Applicazione manuale

In una console **con privilegi elevati**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

Il failsafe modifica il DNS solo se AdGuard risponde. Se AdGuard non risponde,
entra in modalità di emergenza per non lasciare la macchina senza rete.

## Verifica

### 1. Configurazione per interfaccia

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Risultato atteso: ogni interfaccia non-loopback con un IP mostra `127.0.0.1` per
IPv4 e, se IPv6 è abilitato, `::1`. Non deve rimanere alcun `192.168.0.1` o `fec0:...`
su un'interfaccia con un IP. Su questa macchina IPv6 è disabilitato, quindi è richiesto
solo IPv4.

### 2. AdGuard in ascolto su IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

Deve comparire `127.0.0.1` e, se IPv6 è abilitato, anche `::1`; il processo
proprietario deve essere `AdGuardHome`.

### 3. Query reale su entrambi i protocolli

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

La query IPv4 deve restituire una risposta A senza uscire dalla macchina. La query
IPv6 si applica solo se lo stack IPv6 è abilitato.

### 4. Suite completa

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Il controllo 17 deve mostrare IPv4 come corretto e, se IPv6 è abilitato, anche `::1`:

```text
[17] Real Windows DNS points to the fortress over IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Risultato della verifica

Verificato il 2026-11-30: le sei interfacce non-loopback con un IP usano
`127.0.0.1`; IPv6 è disabilitato per criterio e non ci sono indirizzi IPv6 sulla
macchina. La suite completa supera 23/23 controlli con il controllo 17 adattato a tale stato.

## Limiti

- **Loopback:** escluso dalla configurazione; non è un percorso di uscita.
- **Interfacce senza IP:** non vengono toccate perché non possono risolvere.
- **VPN:** una VPN può imporre il proprio DNS alla connessione. Se succede,
  rivedere la sua configurazione o aggiungere un'esclusione esplicita.
- **Modalità di emergenza:** se AdGuard smette di rispondere, il failsafe imposta
  IPv4 pubblici per ripristinare la rete e disabilita le regole anti-leak. È una
  modalità di ripristino, non lo stato normale.
- **Reti solo IPv6:** richiedono IPv6 abilitato e un upstream IPv6 raggiungibile;
  il profilo attuale usa il bridge locale DoH/Tor o la DNSPort di Tor su IPv4.
- **IPv6 disabilitato:** `::1` non viene configurato perché non esiste alcun
  indirizzo IPv6 utilizzabile; non c'è alcun leak attraverso tale protocollo.

## Rollback

Per riportare gli adattatori al DNS automatico:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

Successivamente, se si desidera mantenere la fortezza, applicare nuovamente il
failsafe e rigenerare il manifesto di integrità:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

---

## Aggiornamento v2.2.9

Questa traduzione si basa sulla versione 2.2.3 conservata nel backup locale. Le novità 2.2.4–2.2.9 (installer verificato SHA-256/Authenticode, notifiche Snort fail-closed via Tor, failsafe DNS tollerante, 55 regole Snort e 12 lingue) sono in [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
