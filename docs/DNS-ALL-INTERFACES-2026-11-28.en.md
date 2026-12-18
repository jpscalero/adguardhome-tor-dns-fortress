# DNS on all interfaces (IPv4/IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**Date:** 2026-11-28
**Update:** 2026-11-30
**Scope:** Windows 11, AdGuard Home + Tor + DoH/Tor bridge

> **Current state:** this machine has IPv6 disabled by policy
> (`DisabledComponents=255`) and there are no IPv6 addresses on the interfaces.
> That is why the active configuration is IPv4 `127.0.0.1`; the IPv6
> instructions in this document only apply if the IPv6 stack is enabled.

## Problem

The fortress only pinned IPv4 `127.0.0.1`. Wi-Fi kept the router's DNS
(`192.168.0.1`) and several interfaces, including virtual Wi-Fi, Bluetooth,
disconnected adapters and the VirtualBox host-only adapter, kept the IPv6 DNS
servers `fec0:0:0:ffff::1/2/3`. That left a path through which a connection could
resolve outside AdGuard.

## Applied scope

**Every non-loopback interface with at least one IPv4 or IPv6 address** is
configured, even if disconnected. This includes:

- Ethernet and Wi-Fi.
- Virtual and hidden adapters, such as the virtual Wi-Fi interfaces.
- Bluetooth.
- Disconnected adapters with a link-local address.

Each interface receives:

- IPv4: `127.0.0.1` (always).
- IPv6: `::1` only if the IPv6 stack is enabled. With `DisabledComponents=255`
  IPv6 is left alone because there is no address to use.

The loopback pseudo-interface is excluded because it is not a network exit.
Interfaces without an IP address (WAN Miniport, Teredo, etc.) are not touched.

## Changes

| File | Change |
|---|---|
| `scripts/failsafe-dns.ps1` | Keeps IPv4 on every non-loopback interface with an IP and adds IPv6 `::1` if enabled; includes disconnected Wi-Fi. |
| `scripts/install_fortress.ps1` | Applies `127.0.0.1` and, if IPv6 is enabled, `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` applies IPv4 and, where applicable, IPv6 to interfaces with an IP. |
| `scripts/test_fortress.ps1` | Check 17 requires IPv4 `127.0.0.1`; with IPv6 enabled it also requires `::1`, listening on `::1:53` and a real query. |

## Manual application

In an **elevated** console:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

The failsafe only changes DNS if AdGuard answers. If AdGuard does not answer, it
enters emergency mode so as not to leave the machine without a network.

## Verification

### 1. Configuration per interface

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Expected result: every non-loopback interface with an IP shows `127.0.0.1` for
IPv4 and, if IPv6 is enabled, `::1`. No `192.168.0.1` or `fec0:...` should remain
on an interface with an IP. On this machine IPv6 is disabled, so only IPv4 is
required.

### 2. AdGuard listens on IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

`127.0.0.1` must appear and, if IPv6 is enabled, `::1` too; the owning process
must be `AdGuardHome`.

### 3. Real query over both protocols

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

The IPv4 query must return an A answer without leaving the machine. The IPv6
query only applies if the IPv6 stack is enabled.

### 4. Full suite

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Check 17 must show IPv4 as correct and, if IPv6 is enabled, `::1` as well:

```text
[17] Real Windows DNS points to the fortress over IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Verification result

Verified on 2026-11-30: the six non-loopback interfaces with an IP use
`127.0.0.1`; IPv6 is disabled by policy and there are no IPv6 addresses on the
machine. The full suite passes 23/23 with check 17 adapted to that state.

## Limits

- **Loopback:** excluded from the configuration; it is not an exit route.
- **Interfaces without an IP:** not touched because they cannot resolve.
- **VPN:** a VPN can impose its own DNS on connect. If that happens, review its
  configuration or add an explicit exclusion.
- **Emergency mode:** if AdGuard stops answering, the failsafe sets public IPv4
  to recover the network and disables the anti-leak rules. It is a recovery mode,
  not the normal state.
- **IPv6-only networks:** they require IPv6 enabled and a reachable IPv6
  upstream; the current profile uses the local DoH/Tor bridge or Tor DNSPort over
  IPv4.
- **IPv6 disabled:** `::1` is not configured because there is no usable IPv6
  address; there is no leak through that protocol.

## Rollback

To return the adapters to automatic DNS:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

Afterwards, if you want to keep the fortress, apply the failsafe again and
regenerate the integrity manifest:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```
