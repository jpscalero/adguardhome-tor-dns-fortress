# DNS en todas las interfaces (IPv4/IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**Fecha:** 2026-11-28
**Actualización:** 2026-11-30
**Ámbito:** Windows 11, AdGuard Home + Tor + puente DoH/Tor

> **Estado actual:** este equipo tiene IPv6 deshabilitado por política
> (`DisabledComponents=255`) y no hay direcciones IPv6 en las interfaces. Por
> eso la configuración activa es IPv4 `127.0.0.1`; las instrucciones IPv6 de
> este documento solo aplican si se habilita la pila IPv6.

## Problema

La fortaleza solo fijaba IPv4 `127.0.0.1`. La Wi-Fi conservaba el DNS del
router (`192.168.0.1`) y varias interfaces, incluidas Wi-Fi virtuales,
Bluetooth, adaptadores desconectados y el adaptador host-only de VirtualBox,
conservaban los DNS IPv6 `fec0:0:0:ffff::1/2/3`. Eso dejaba una vía por la que
una conexión podía resolver fuera de AdGuard.

## Alcance aplicado

Se configuran **todas las interfaces no-loopback que tengan al menos una
dirección IPv4 o IPv6**, aunque estén desconectadas. Esto incluye:

- Ethernet y Wi-Fi.
- Adaptadores virtuales y ocultos, como las interfaces Wi-Fi virtuales.
- Bluetooth.
- Adaptadores desconectados con dirección link-local.

Cada interfaz recibe:

- IPv4: `127.0.0.1` (siempre).
- IPv6: `::1` solo si la pila IPv6 está habilitada. Con
  `DisabledComponents=255` no se toca IPv6 porque no hay dirección que usar.

El pseudointerfaz de loopback se excluye porque no es una salida de red. Las
interfaces sin dirección IP (WAN Miniport, Teredo, etc.) no se tocan.

## Cambios

| Fichero | Cambio |
|---|---|
| `scripts/failsafe-dns.ps1` | Mantiene IPv4 en todas las interfaces no-loopback con IP y añade IPv6 `::1` si está habilitado; incluye Wi-Fi desconectada. |
| `scripts/install_fortress.ps1` | Aplica `127.0.0.1` y, si IPv6 está habilitado, `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` aplica IPv4 y, si procede, IPv6 a las interfaces con IP. |
| `scripts/test_fortress.ps1` | La comprobación 17 exige IPv4 `127.0.0.1`; con IPv6 habilitado exige además `::1`, escucha en `::1:53` y consulta real. |

## Aplicación manual

En una consola **elevada**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

El failsafe solo cambia el DNS si AdGuard responde. Si AdGuard no responde,
entra en modo emergencia para no dejar el equipo sin red.

## Verificación

### 1. Configuración por interfaz

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Resultado esperado: cada interfaz no-loopback con IP muestra `127.0.0.1` para
IPv4 y, si IPv6 está habilitado, `::1`. No debe quedar `192.168.0.1` ni
`fec0:...` en una interfaz con IP. En este equipo IPv6 está desactivado, así
que solo se exige IPv4.

### 2. AdGuard escucha en IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

Debe aparecer `127.0.0.1` y, si IPv6 está habilitado, también `::1`; el proceso
propietario debe ser `AdGuardHome`.

### 3. Consulta real por ambos protocolos

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

La consulta IPv4 debe devolver una respuesta A sin salir del equipo. La
consulta IPv6 solo aplica si la pila IPv6 está habilitada.

### 4. Suite completa

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

La comprobación 17 debe mostrar IPv4 como correcto y, si IPv6 está habilitado,
también `::1`:

```text
[17] DNS real de Windows apunta a la fortaleza en IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Resultado de la verificación

Verificado el 2026-11-30: las seis interfaces no-loopback con IP usan
`127.0.0.1`; IPv6 está deshabilitado por política y no hay direcciones IPv6 en
el equipo. La suite completa pasa 23/23 con la comprobación 17 adaptada a ese
estado.

## Límites

- **Loopback:** se excluye de la configuración; no es una ruta de salida.
- **Interfaces sin IP:** no se tocan porque no pueden resolver.
- **VPN:** una VPN puede imponer su propio DNS al conectar. Si ocurre, hay que
  revisar su configuración o añadir una exclusión explícita.
- **Modo emergencia:** si AdGuard deja de responder, el failsafe pone IPv4
  público para recuperar la red y desactiva las reglas anti-fuga. Es un modo de
  recuperación, no el estado normal.
- **Redes IPv6-only:** requieren IPv6 habilitado y un upstream IPv6 accesible;
  el perfil actual usa el puente DoH/Tor local o Tor DNSPort por IPv4.
- **IPv6 deshabilitado:** no se configura `::1` porque no existe una dirección
  IPv6 utilizable; no hay fuga por ese protocolo.

## Reversión

Para devolver los adaptadores a DNS automático:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

Después, si se quiere mantener la fortaleza, aplicar de nuevo el failsafe y
regenerar el manifiesto de integridad:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```
