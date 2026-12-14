# Resolución de problemas

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md)

## Sin Internet después de instalar

1. Comprueba que AdGuard responde:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Ejecuta el failsafe con traza:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Si el log dice `MODO EMERGENCIA`, el DNS ya está en `1.1.1.1` y las reglas
   anti-fuga están apagadas: recuperaste la red. Revisa por qué AdGuard no
   arranca (`AdGuardHome.log`).

## «Puerto 53 en uso» o AdGuard no arranca

`SharedAccess` (ICS) secuestra el puerto. El instalador lo neutraliza; si algo lo
reactiva (una actualización, el punto de acceso móvil), vuelve a ejecutar:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Aviso: con `SharedAccess` desactivado, el **punto de acceso móvil de Windows no
funciona**. El tethering USB sí.

## El DNS funciona pero los dominios `.onion` no

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

Si no hay endpoint, el `torrc` no tiene `DNSPort`. Copia `config/torrc.template` y
reinicia Tor.

## Tor conecta pero la latencia es altísima

Es esperable: cada consulta fría cruza tres saltos. Verifica que la caché de
AdGuard esté activa y que `MaxCircuitDirtiness` no sea demasiado bajo (1800 s es
el valor recomendado). Si el ISP estrangula Tor, activa bridges en el `torrc`.

## El centinela no arranca o se reinicia en bucle

El watchdog ya no lo relanza si faltan credenciales. Comprueba:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Causas típicas:

| Síntoma en el log | Causa | Solución |
|---|---|---|
| `falta ADGUARD_PASSWORD` | `.env` ausente o vacío | Crear `config/.env` desde `.env.example` |
| `AI_MODE=aggregate sin GEMINI_API_KEY` | Falta la clave | Poner la clave o `AI_MODE=off` |
| `Sin lanzador` en `watchdog.log` | No se copiaron los `.cmd` | Ejecutar el instalador de nuevo |

## Muchos procesos `wscript.exe` acumulados

Era el bug de la versión 1.0.0: el watchdog lanzaba un lanzador nuevo cada 30 s sin
comprobar si ya había uno en vuelo. La versión 2.0.0 lo evita con detección de
lanzadores en curso y enfriamiento de 5 minutos. Para limpiar los que queden:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome o Edge ignoran el filtrado

Tienen su propio DoH. Aplica la política y comprueba en `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## La suite dice AVISO en el check del decoy

Si el decoy lo lanzó SYSTEM, su línea de comandos no es legible sin elevación. Es
un **aviso**, no un fallo real: ejecuta la suite como administrador.

## Quiero deshacerlo todo

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Conserva configuración, logs y respaldos salvo que añadas `-RemoveData`.

## El watchdog no actualiza el heartbeat (test 13)

Si `watchdog.heartbeat` tiene horas o días, comprueba la tarea y su identidad:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard ejecuta un `permcheck` que puede quitar SYSTEM del ACL del directorio.
Por eso el watchdog debe correr con la cuenta de usuario administrador en S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Si el archivo no se puede leer/escribir, repara su ACL con una consola elevada:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

No vuelvas a registrar el watchdog como SYSTEM: el ACL puede eliminarlo en el
siguiente arranque de AdGuard.

## Wi-Fi o IPv6 siguen usando el router

Si una interfaz conserva `192.168.0.1` o un DNS IPv6 `fec0:...`, el problema no
está en AdGuard sino en la configuración del adaptador. Comprueba todas las
interfaces, incluidas las virtuales y desconectadas:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

En una consola **elevada**, vuelve a aplicar el failsafe:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

El estado correcto es `127.0.0.1` para IPv4 en todas las interfaces
no-loopback con dirección IP. Si la pila IPv6 está habilitada, añade `::1` y la
comprobación 17 hace una consulta real por IPv6. Si está deshabilitada por
política (`DisabledComponents=255`), no hay dirección IPv6 que configurar y la
suite acepta IPv4 como estado completo. Detalle:
[docs/DNS-ALL-INTERFACES-2026-11-28.md](DNS-ALL-INTERFACES-2026-11-28.md).

## El DNS vuelve solo a 127.0.0.1

Es el comportamiento esperado del failsafe `AdGuardHome_DNS_Failsafe`: si
AdGuard responde, adopta `127.0.0.1` para que el sistema no quede sin DNS. No es
una fuga ni un fallo del test 17.

Las reglas `AdGuard_Block_Outbound_DNS_UDP` y
`AdGuard_Block_Outbound_DNS_TCP` bloquean el puerto 53 para **cualquier**
programa (`Program=Any`), incluido el router. Por eso DHCP (`192.168.0.1`) no
resuelve; el único estado funcional es `127.0.0.1`. Comprueba con:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

El script `test-dhcp-mode.ps1` es un diagnóstico: desactiva temporalmente las
reglas DNS 53, mide DHCP y **restaura solo** `127.0.0.1`, las reglas y las
tareas. No lo uses como configuración permanente. Para fijar el DNS de forma
deliberada usa:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

En esta red el router rechaza DNS incluso con las reglas desactivadas, así que
DHCP no resuelve. No abras el puerto 53 esperando arreglarlo.

## NetBIOS sigue en 1/2 después del hardening

El registro ya está en `NetbiosOptions=2`, pero el adaptador puede conservar el
estado anterior hasta reiniciar. Ejecuta `harden-network-protocols.ps1` y
reinicia Windows; no hace falta volver a ejecutar el hardening.

## Acceso denegado a fortress.manifest.json (test 21)

El manifiesto no contiene secretos y debe poder leerse sin elevación. En una
consola elevada:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Regenera el manifiesto después de cambiar scripts; si no, el test 21 también
fallará por hash desactualizado.

## Tor bloqueado: puentes (`tor-bridges.ps1`)

Si el bootstrap de Tor se atasca o la salida falla de forma persistente:

```powershell
# Diagnóstico y validación previa del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Asegurar ControlPort 9051 si el torrc no lo tiene
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Simular y aplicar snowflake (o obfs4 con -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revertir puentes
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Alertas que no llegan (`fortress-alerts.ps1`)

1. Comprueba el estado actual (sin exponer tokens):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Verifica que `ALERTS_ENABLED=1` esté en `config\.env`.
3. `NTFY_URL` solo acepta `https://` o `http://127.0.0.1` / `http://localhost`
   (las URLs HTTP externas se rechazan para no filtrar el nombre del equipo en
   claro).
4. Si una alerta se omitió con `rate-limited`, está dentro de la ventana
   `ALERT_MIN_INTERVAL` (por defecto 300 s por código).

## Rotación revertida (`rotate-upstream.ps1`)

Si `rotate-upstream.ps1` revierte el cambio (`rolledBack=true` en
`data\upstream-rotation.state.json`), se restauró automáticamente el respaldo
`.bak-rotation-*` porque falló `--check-config`, algún invariante del YAML o la
sonda DNS posterior en `127.0.0.1:53`. Comprueba los candidatos y simula sin
escribir:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## Un sitio legítimo muestra `ERR_ADDRESS_INVALID` (p. ej. `netflix.com`)

Snort funciona en modo IDS pasivo y **no** bloquea páginas web. Si el navegador muestra `ERR_ADDRESS_INVALID`, AdGuard Home está respondiendo `0.0.0.0` porque el servicio figura en `filtering.blocked_services.ids` o en una regla de bloqueo en `C:\AdGuardHome\AdGuardHome.yaml`.

1. Comprueba qué regla lo bloquea en el panel web (`http://127.0.0.1:3000` -> *Filtros -> Servicios bloqueados* o *Registro de consultas*).
2. Retira el servicio correspondiente de *Servicios bloqueados* y purga la caché DNS de Windows (`Clear-DnsClientCache`) + recarga con `Ctrl+F5`.

## `snort.exe -V` o `SnortIDS` falla por DLLs x86 o `Npcap`

El instalador oficial de Snort 2.9.20 Win64 incluye DLLs WinPcap de 32 bits (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) dentro de `C:\Snort\bin\`. Ejecuta `scripts\setup-snort.ps1` (o muévelas a `C:\Snort\bin\legacy-x86-winpcap-bak\` y añade `C:\Windows\System32\Npcap` al `PATH` del sistema) sin tocar `WinDivert`.

Para verificar toda la pila en 1 clic, haz doble clic en `COMPROBAR_SNORT.cmd` (o `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).
