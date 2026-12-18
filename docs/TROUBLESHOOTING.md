# Resolución de problemas

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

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

---

## Uso en universidades, centros de trabajo y con VPN

Conectar un equipo protegido con **The Fortress** en una red institucional (campus universitario, *eduroam*, hospital, oficina) o combinarlo con una **VPN** (institucional o comercial) introduce interacciones específicas entre el firewall WFP local, los túneles Tor/WinDivert y los adaptadores virtuales. Si se pierde Internet en estos escenarios, aquí tienes el diagnóstico exacto capa por capa.

```mermaid
flowchart TD
    Red["🏫 Red Universitaria / VPN"] --> Gate{"¿Portal cautivo o bloqueo Tor/53?"}
    Gate -->|"Portal cautivo / Sin internet previo"| Fail1["⚠️ Failsafe ve 127.0.0.1:53 TCP vivo<br/>No pasa a EMERGENCIA; Firewall bloquea :53 DHCP"]
    Gate -->|"Firewall NGFW bloquea Tor o UDP :53"| Fail2["⚠️ Tor 9050 o Unbound 5335 bloqueados<br/>Puente 5336 devuelve SERVFAIL"]
    Gate -->|"VPN Split-DNS o Kill-Switch activa"| Fail3["⚠️ failsafe/analyzer fuerzan 127.0.0.1 en NIC VPN<br/>Bloqueo :53/NRPT rompe intranet o Kill-Switch"]
    Gate -->|"Filtro HaGeZi + GoodbyeDPI MTU"| Fail4["⚠️ filter_52 bloquea host VPN o WinDivert<br/>fragmenta paquetes con MTU bajo"]
```

### Escenario 1: Corte de Internet en universidad / centro usando solo el DNS de la fortaleza

Aunque todavía **no** hayas encendido ninguna VPN, es habitual perder la conexión al conectarte al Wi-Fi o cable de un centro por cinco motivos técnicos concretos:

1. **Portal cautivo atascado en bucle cerrado (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` comprueba si AdGuard está vivo abriendo un socket TCP a `127.0.0.1:53` (`Test-AdGuard53`), no resolviendo dominios reales (precisamente para evitar falsos positivos si solo falla un upstream).
   - Como `AdGuardHome.exe` sigue activo localmente, el failsafe **no entra en `MODO EMERGENCIA`**: mantiene `127.0.0.1` en el adaptador Wi-Fi y mantiene activas `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`).
   - El router del campus intercepta o exige usar su DNS DHCP interno (`10.x.x.x` / `172.16.x.x`) para redirigir al portal web de inicio de sesión, y corta el tráfico hacia Internet hasta autenticarte. Resultado: Tor (`9050`) no puede completar el *bootstrap*, `doh-tor-bridge.js` (`5336`) devuelve `SERVFAIL` y Windows tampoco puede resolver el portal por UDP `:53` al estar bloqueado por Firewall.
2. **Cortafuegos universitario que bloquea nodos Tor directos o DoH públicos**:
   - Muchos campus utilizan cortafuegos NGFW/IPS que bloquean los puertos o huellas TLS de Tor (`9001`, `9030`, directorios Tor) y bloquean las IPs públicas de DoH.
   - Síntoma: Windows indica acceso limitado o *Sin acceso a Internet*; `127.0.0.1:53` escucha, pero las consultas no cacheadas expiran (`upstream_timeout: 5s` en `AdGuardHome.yaml` expira incluso antes que los `12s` del puente `doh-tor-bridge.js`).
   - Solución: activar **puentes (`snowflake` u `obfs4`)** con `scripts\tor-bridges.ps1` y usar el perfil **`censorship`** (`upstream_timeout: 10s`).
3. **Inspección TLS (proxy MITM institucional) o proxy WPAD/PAC obligatorio**:
   - `doh-tor-bridge.js` valida estrictamente el certificado TLS del servidor DoH remoto (`dns.quad9.net`, `cloudflare-dns.com`) mediante DoH a IPs fijas sobre SOCKS5. Si el centro fuerza un proxy HTTPS con certificado propio antes de salir o intercepta SSL sin puente Tor funcional, la conexión TLS falla cerrada.
   - Además, `scripts/harden-network-protocols.ps1` fija `AutoDetect = 0` y `DisableWpad = 1`: si el centro exige autodescubrimiento WPAD/PAC para dar salida HTTP/HTTPS a los navegadores, la navegación web quedará bloqueada aunque el DNS responda.
4. **Uso del perfil `privacy` (Unbound recursivo `:5335`)**:
   - El perfil `privacy` hace consultas DNS directas en claro (`53/UDP`) desde Unbound hacia los servidores raíz/TLD/autoritativos. Casi todas las redes universitarias y públicas bloquean el tráfico saliente al puerto `53/UDP` que no vaya a su propio servidor DNS interno, provocando `SERVFAIL` total hasta volver al perfil `tor`.
5. **Interferencia de `GoodbyeDPI` (`WinDivert64.sys`) con NAC 802.1X o MTU estricto**:
   - Si el centro usa control de acceso a red (*NAC*), portales 802.1X o cajas *middlebox* sensibles a la fragmentación de `ClientHello` TLS / manipulación TTL, `GoodbyeDPI` puede hacer que todas las conexiones HTTPS se queden colgadas (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) incluso cuando el DNS funciona.

### Escenario 2: Corte de Internet usando una VPN + el DNS de la fortaleza

Cuando activas una **VPN** (universitaria como *Cisco AnyConnect*, *Palo Alto GlobalProtect*, *FortiClient*, *OpenVPN*, *WireGuard*; o comercial como *Mullvad*, *ProtonVPN*, *Tailscale*) encima de **The Fortress**, pueden colisionar **siete mecanismos al mismo tiempo** y cortar tanto la intranet del centro como Internet:

1. **Secuestro del adaptador virtual VPN por `failsafe-dns.ps1` y `fortress-analyzer.ps1`**:
   - Tanto `Get-TargetAdapters` (`failsafe-dns.ps1`) como `Get-FortressAdapters` (`fortress-analyzer.ps1`) enumeran todos los adaptadores (`Get-NetAdapter -IncludeHidden`) que tengan IP y no se llamen `*Loopback*`, lo que **incluye la tarjeta virtual de la VPN** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - Cada `1–2 minutos` reescriben el DNS de la interfaz virtual VPN devolviéndolo a `127.0.0.1` (y `::1`) y reactivan `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Ruptura de Split-DNS, Intranet universitaria y reglas NRPT de Windows**:
   - Las VPN universitarias suelen inyectar un DNS privado interno (`10.x.x.x` / `172.16.x.x`) y reglas **NRPT** (*Name Resolution Policy Table*) para resolver dominios internos (`*.uni.local`, bibliotecas, campus) a través del túnel.
   - Al forzar `127.0.0.1` en el adaptador VPN, AdGuard envía esos nombres internos por Tor hacia Quad9/Cloudflare, devolviendo `NXDOMAIN`. Y si Windows intenta usar la tabla NRPT hacia la IP del DNS VPN por UDP/TCP `:53`, la regla `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) lo bloquea en silencio. Muchos clientes VPN corporativos detectan la manipulación DNS y **cierran el túnel o bloquean toda la red por seguridad**.
3. **Conflicto frontal con el *Kill-Switch* / WFP de VPN comerciales (Full-Tunnel)**:
   - Clientes VPN con protección *anti-DNS-leak* bloquean por firewall cualquier tráfico hacia `127.0.0.1:53` o hacia fuera del túnel mientras las reglas de The Fortress (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) bloquean cualquier intento de usar los DNS del proveedor VPN. Ninguna de las dos pilas deja pasar consultas DNS: pérdida total de conectividad (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Bloqueo del propio endpoint VPN por la lista `HaGeZi filter_52`**:
   - En `config/AdGuardHome.template.yaml` viene activada por defecto la lista **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)**. Si la VPN intenta resolver el dominio de su pasarela (`vpn.universidad.edu` o servidores comerciales) a través de AdGuard Home, esa lista puede devolver `0.0.0.0` / `NXDOMAIN` e impedir que el túnel se conecte o reconecte.
5. **Reconstrucción de circuitos Tor sobre VPN y choque de timeouts (`5s` vs `12s`)**:
   - Al levantarse o caer la VPN cambia la tabla de rutas por defecto de Windows; los circuitos activos de `tor.exe` (`9050`) pierden su ruta física y deben renegociar 3 saltos *dentro* del túnel VPN. Durante esos 10–30 segundos —o si la VPN tiene alta latencia—, el timeout de `5s` en AdGuard (`upstream_timeout: 5s`) corta la petición antes de que `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) termine, inundando de `SERVFAIL`.
6. **Fragmentación doble por `GoodbyeDPI` + MTU reducido de VPN**:
   - Túneles como WireGuard (`MTU ~1420`) u OpenVPN/IPsec (`MTU 1280–1380`) reducen la carga útil IP. Si `GoodbyeDPI` (`WinDivert`) fragmenta cabeceras TCP o altera TTL sobre un tráfico ya encapsulado o en conmutación de interfaz, las sesiones HTTPS se congelan tras resolver DNS.
7. **Colisión de rangos privados con `VirtualAddrNetworkIPv4 10.192.0.0/10` de Tor**:
   - En `config/torrc.template`, Tor mapea `.onion` en `10.192.0.0/10` (`10.192.0.0`–`10.255.255.255`). Si la red universitaria o el pool DHCP de la VPN asignan IPs en ese mismo segmento, habrá conflicto de enrutamiento con tráfico local/VPN.

### Diagnóstico específico en entorno universitario o con VPN

Ejecuta estos comandos en **PowerShell como Administrador** para ver exactamente qué está cortando la red:

```powershell
# 1. Ver DNS asignado en cada interfaz (incluidas interfaces VPN y ocultas)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Comprobar reglas NRPT corporativas/universitarias y rutas VPN
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Revisar estado del puente DoH/Tor, timeouts y acciones del failsafe/analyzer
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Probar si el problema es resolución DNS, Tor o tráfico TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### Cómo resolverlo y operar de forma segura en universidad / VPN

#### Opción A: Convivencia manteniendo AdGuard + Tor (VPN universitaria Split-DNS o red con censura)

1. Si la VPN falla al conectar, revisa el Registro de consultas (`http://127.0.0.1:3000`) y añade en *Reglas personalizadas* una excepción prioritaria para tu dominio VPN si `HaGeZi filter_52` lo bloquea:
   ```adblock
   @@||vpn.tu-universidad.edu^$important
   ```
2. Sube el margen de timeout cambiando al perfil `censorship` (`upstream_timeout: 10s`) y, si el campus bloquea Tor directo, activa puentes `snowflake`:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Si las webs HTTPS se cuelgan con VPN activa o en eduroam pese a resolver DNS, detén temporalmente solo `GoodbyeDPI` (el túnel DNS sobre Tor sigue intacto):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Si la intranet o VPN usa el rango `10.192.0.0/10`, cambia `VirtualAddrNetworkIPv4` en `%APPDATA%\tor\torrc` (o `C:\AdGuardHome\tor\torrc`) a `172.16.0.0/12` y reinicia `tor`.

#### Opción B: Pausa temporal limpia (portales cautivos, WPAD/PAC obligatorio o VPN Full-Tunnel con Kill-Switch)

> **Importante:** No basta con ejecutar `failsafe-dns.ps1 -Restore`, porque las tareas `AdGuardHome_Fortress_Analyzer` (1 min), `AdGuardHome_Fortress_Failsafe` (2 min), `AdGuardHome_Fortress_Watchdog` (5 min) y `AdGuardHome_Fortress_Guard` (10 min) restaurarían `127.0.0.1` y las reglas de firewall automáticamente al cabo de unos minutos.

**1. Pausar la fortaleza para autenticar el portal cautivo o usar VPN corporativa incompatibles:**
```powershell
$fortressTasks = @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)
foreach ($t in $fortressTasks) {
  Stop-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
  Disable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
}
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
  Where-Object { $_.CommandLine -like '*watchdog.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

# Devolver adaptadores a DHCP automatico y apagar reglas anti-fuga WFP
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Solo si el centro exige WPAD / PAC proxy obligatorio:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. Reactivar toda la fortaleza al terminar (tras superar el portal cautivo o desconectar la VPN):**
```powershell
foreach ($t in @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)) {
  Enable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
  Start-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
}
# Si hiciste -Undo de red antes:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## Catálogo adicional de posibles cortes de conexión a Internet

Además de los escenarios universitarios y de VPN, la siguiente tabla cubre el resto de fallos conocidos capaces de dejar el equipo total o parcialmente sin acceso a Internet:

| Causa del corte | Síntoma típico | Diagnóstico exacto | Solución |
|---|---|---|---|
| **Portal cautivo en hotel / aeropuerto / tren** | Wi-Fi dice «Conectado, sin Internet»; el navegador no abre la página de acceso ni webs HTTPS. | `failsafe-dns.ps1` ve `127.0.0.1:53` vivo y bloquea UDP `:53` hacia el DHCP del router. | Ejecutar temporalmente la **Opción B (Pausa temporal limpia)** de la sección anterior para autenticar el portal y reactivar después. |
| **Reloj del sistema desfasado (NTP / pila CMOS / dual-boot)** | Casi **todos** los dominios fallan (`SERVFAIL`) y Tor no termina el bootstrap aunque la red física tenga salida. | Comprobar hora con `Get-Date` y `w32tm /query /status`. Tor rechaza consensos fuera de ventana horaria y DNSSEC (`enable_dnssec: true`) invalida firmas `RRSIG` válidas. | Sincronizar reloj manualmente (`w32tm /resync /force` o Ajustes de Hora de Windows) y reiniciar `tor` y `AdGuardHome`. |
| **Perfil `privacy` (Unbound `5335`) en ISP/router que filtra `:53` saliente** | Al pasar a `-Profile privacy` se pierde toda navegación al instante; en `tor` vuelve. | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` agota tiempo: la red corta UDP/TCP `:53` saliente directo de Unbound. | Volver al perfil `tor`: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **Red IPv6-only o RDNSS `fec0:...` con `aaaa_disabled: true`** | Redes móviles o campus dual-stack asignan solo IPv6 funcional o servidor DHCPv6 ajeno. | `Get-DnsClientServerAddress -AddressFamily IPv6` muestra DNS del operador o errores de ruta IPv4 en `Get-NetRoute`. | En redes con pila IPv6 nativa real y sin IPv4 operativo, revisa `ClientUseIPv6` en `torrc` y `aaaa_disabled` en `AdGuardHome.yaml`, o pausa temporalmente con Opción B. |
| **Cambio rápido Wi-Fi ↔ Ethernet/Dock USB o despertar de hibernación** | Tras reanudar el portátil o enchufar un adaptador Ethernet USB-C (`Ethernet 2`), todo da timeout durante 30–90 s o no resuelve. | `watchdog.ps1` solo sincroniza `bind_hosts` para alias literales `Wi-Fi` y `Ethernet`, y las sesiones TCP/TLS previas de Tor y `doh-tor-bridge.js` quedan colgadas. | `Restart-Service tor -Force`, reiniciar tarea `AdGuardHome_Fortress_DoHBridge`, `Clear-DnsClientCache` y `brave://restart` / `chrome://restart`. |
| **Puente DoH/Tor `5336` detenido o saturado** | `AdGuardHome` responde en `:53` TCP, pero toda consulta no cacheada devuelve `SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336` falla o `Get-Content C:\AdGuardHome\doh-bridge.log -Tail 30` muestra errores TLS/SOCKS5 consecutivos. | Ejecutar `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` o reiniciar manualmente `AdGuardHome_Fortress_DoHBridge`. |
| **Cierre manual/crash de `AdGuardHome` antes de correr el failsafe (ventana de 2 min)** | Navegación cortada súbitamente tras parar AdGuard a mano. | `Get-Service AdGuardHome` está `Stopped` mientras `AdGuard_Block_Outbound_DNS_UDP/TCP` siguen en `Enabled=True`. | Iniciar `Start-Service AdGuardHome` o ejecutar de inmediato `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace`. |
| **Incompatibilidad de `GoodbyeDPI` con EDR, Anticheats o DPI del ISP** | `Resolve-DnsName github.com -Server 127.0.0.1` funciona, pero el navegador falla con `ERR_CONNECTION_RESET` o carga infinita. | Al detener el servicio `GoodbyeDPI` la página carga al instante. | `Stop-Service GoodbyeDPI -Force` (si el corte persiste al reiniciar, ajustar modo en servicio o mantener DNS/Tor sin `WinDivert`). |
| **Falso bloqueo selectivo (`ERR_ADDRESS_INVALID` / listas HaGeZi / Centinela AI)** | Uno o varios sitios legítimos concretos dejan de abrir dando sensación de caída parcial. | En `http://127.0.0.1:3000` (*Registro de consultas*) el dominio aparece bloqueado (`0.0.0.0` por `blocked_services` o regla de `ai_dns_guard.js`). | Desbloquear el servicio o añadir excepción `@@||dominio^$important`, y ejecutar `Clear-DnsClientCache` + `Ctrl+F5`. |
| **Entry Guard de Tor caído o estrangulado por el ISP** | Tor está `Running` y `9050` escucha, pero `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` falla sin parar. | `scripts\tor-bridges.ps1 -Check` reporta fallo persistente de salida o bootstrap estancado. | Rotar circuito o activar puente `snowflake` / `obfs4`: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Comprobación Cero Confianza (verificar que no hay nada falso)

Si quieres comprobar de forma empírica e independiente (más allá de `test_fortress.ps1` y `verify_snort.ps1`) que el firewall bloquea fugas reales hacia `8.8.8.8`/`853`, que DNSSEC rechaza `dnssec-failed.org`, que Tor cambia tu IP de salida sin usar tu ISP, que `alert.ids` crece en bytes ante tráfico real y que el Watchdog resucita servicios caídos en menos de `40 s`, sigue las 8 pruebas de **[VERIFICACION-CERO-CONFIANZA.md](VERIFICACION-CERO-CONFIANZA.md)**.
