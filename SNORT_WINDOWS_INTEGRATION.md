# Integración Nativa de Snort 2.9.x IDS en Windows 11 ("The Fortress")

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Estado:** Integración verificada y operativa en modo pasivo IDS sobre Windows 11 Pro sin interferir con AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) ni GoodbyeDPI (`WinDivert64.sys`).

> **Repositorio y release propios de Snort:** [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress) (release `v1.0.0`, paquete `snort-fortress-v1.0.0.zip`). Su instalador `INSTALAR_SNORT.cmd` funciona en dos modos que se detectan automáticamente:
>
> - **Autónomo (solo Snort):** no requiere AdGuard Home, Tor ni GoodbyeDPI; notificaciones ntfy por HTTPS directo y verificación de 23 checks (`verify_snort.ps1 -Standalone`).
> - **Conjunto (con The Fortress):** ntfy por Tor con respaldo HTTPS directo, respaldo del watchdog/manifiesto en `C:\AdGuardHome\backup-pre-snort` y verificación de 28 checks.
>
> Este documento describe la integración dentro de The Fortress; el repositorio Snort Fortress contiene la guía completa de ambos modos.

---

## 1. Versiones y Componentes Desplegados

| Componente | Versión / Build Verificada | Ruta / Servicio |
| :--- | :--- | :--- |
| **Sistema Operativo** | Microsoft Windows 11 Pro `10.0.26300` (64-bit) | Host Windows |
| **Snort IDS** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64-bit) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | Servicio `GoodbyeDPI` (`Running`, coexiste con `npcap`) |
| **AdGuard Home** | Escucha exclusiva en `127.0.0.1:53` y `::1:53` (TCP/UDP) | Servicio `AdGuardHome` (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · Control `9051` · DNSPort `5350` | Servicio `tor` (`Running`) |

---

## 2. Mapa de Rutas, Servicios y Tareas Programadas

### Archivos en el repositorio

- **Instalador e integrador Snort:** `scripts/setup-snort.ps1` (autodetecta adaptador LAN activo, subred, IP local, puerta de enlace y ruta NPF; admite `-DryRun` y `-Undo`).
- **Plantilla de configuración:** `config/snort.conf.template` (genera `C:\Snort\etc\snort.conf`).
- **Reglas locales versionadas:** `config/local.rules` y `extras/snort/local.rules` (mismo conjunto de **76 reglas** en ASCII, SID `1000001`–`1000133`, con variables `$HOME_NET`, `$LOCAL_IP` y `$GATEWAY_IP`; incluye `1000072` para `/wpad.dat`, `1000113` para DoQ y las 20 reglas `v3.0.0` `1000114`–`1000133` contra DoH bypass, DNS tunneling, fuga `.onion`, C2 moderno, movimiento lateral y LOLBins).
- **Watcher push seguro (`ntfy`):** `scripts/snort-notify.ps1` (desplegado en `C:\Snort\snort-notify.ps1`).
- **Rotación de logs:** `scripts/snort-logrotate.ps1` (desplegado en `C:\Snort\snort-logrotate.ps1`).
- **Watchdog de The Fortress:** `scripts/watchdog.ps1` (desplegado en `C:\AdGuardHome\watchdog.ps1`).
- **Comprobación en 1 clic:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Gestor de Snort:** `GESTOR_SNORT.cmd` + `snort-manager.ps1` (12 opciones: estado, alertas, reglas, configuración, verificación, servicio, rotación, notificaciones, integridad, informe, tareas y ayuda).
- **Reversión completa:** `revert_snort.ps1`.

### Archivos en producción (`C:\Snort` y `C:\AdGuardHome`)

- **Binario Snort:** `C:\Snort\bin\snort.exe` (las DLLs WinPcap x86 incluidas en el paquete de Snort se apartaron a `C:\Snort\bin\legacy-x86-winpcap-bak\` para cargar las DLLs x64 de Npcap).
- **Configuración:** `C:\Snort\etc\snort.conf` (respaldo original en `C:\Snort\etc\snort.conf.orig`).
- **Reglas locales:** `C:\Snort\rules\local.rules`.
- **Preprocesadores:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` y `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Log de alertas (fuente de verdad):** `C:\Snort\log\alert.ids`.
- **Archivo comprimido de rotación:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **Configuración cifrada DPAPI de ntfy:** `C:\Snort\etc\notify.env` (ACL restringida a `SYSTEM`, `Administradores` y `SERVICIO LOCAL` / `S-1-5-19` lectura).
- **Log del watcher:** `C:\Snort\log\notify\snort-notify.log`.
- **Respaldo pre-Snort y manifiesto:** `C:\AdGuardHome\backup-pre-snort\` y `C:\AdGuardHome\fortress.manifest.json`.

### Servicios y Tareas Programadas

- **Servicio Windows `SnortIDS`** (NSSM, `Automatic`, dependencia `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **Tarea `Snort_Notify_Watcher`**: ejecuta `C:\Snort\snort-notify.ps1` al arranque bajo cuenta de privilegios mínimos `S-1-5-19` (`LOCAL SERVICE` / `SERVICIO LOCAL`, reinicio automático ante fallo, lectura con `FileShare.ReadWrite | Delete`, deduplicación `20 s` general / `60 s` descubrimiento y tope de ráfaga de 6 envíos en `15 s` con agrupación de eventos).
- **Tarea `Snort_LogRotate`**: ejecuta `C:\Snort\snort-logrotate.ps1` diariamente a las `03:30` y cada `6 h` (rota y comprime `alert.ids` cuando supera `10 MB` o con `-Force`, conserva 14 archivos `.zip` y purga capturas `snort.log.*` > `24 h`).
- **Tarea `AdGuardHome_Fortress_Watchdog`**: vigila `SnortIDS`, el proceso `snort.exe`, la existencia/crecimiento de `C:\Snort\log\alert.ids` y el proceso `snort-notify.ps1` (`Snort_Notify_Watcher`).

---

## 3. Despliegue en un Nuevo Equipo

1. Instala **Npcap** (con *Loopback Support* activado, sin tocar `WinDivert`) y **Snort 2.9.x Win64** en `C:\Snort` (puedes pasar instaladores locales por parámetro si aún no están presentes).
2. Ejecuta como Administrador:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Verifica todo con doble clic en **`COMPROBAR_SNORT.cmd`** (o ejecutando `verify_snort.ps1`).

---

## 4. Interfaces NPF y Limitaciones en Windows 11

Listado relevante de `snort -W` (requiere `C:\Windows\System32\Npcap` y `C:\Snort\bin` en `PATH` del sistema):

| Rol | Interfaz típica | Ruta NPF | Uso |
| :---: | :--- | :--- | :--- |
| **Principal** | Adaptador físico activo (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` | **Servicio `SnortIDS`**: subred `<SUBRED_LAN>`, tráfico saliente, fugas DNS/DoT, descubrimiento LAN |
| **Opcional** | `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` | **Bajo demanda**: tráfico `127.0.0.1` (AdGuard `127.0.0.1:53`, Tor `9050`, pruebas locales contra `<IP_LOCAL>`) |

### Notas técnicas y limitaciones documentadas

1. **DLLs de 32 bits en el instalador oficial de Snort 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` instala `snort.exe` y `lib\` en 64 bits, pero incluye `wpcap.dll`, `Packet.dll`, `WanPacket.dll` y `npptools.dll` en 32 bits dentro de `C:\Snort\bin\`. Al apartarlas a `legacy-x86-winpcap-bak\` y anteponer `C:\Windows\System32\Npcap` en `PATH` y `AppEnvironmentExtra`, Snort carga las DLLs x64 auténticas de Npcap (`1.89`) sin alterar `WinDivert`.
2. **Checksum offload en NIC Windows:** En `snort.conf.template` se configura `config checksum_mode: none` para que los paquetes salientes capturados por Npcap antes de la descarga de checksum por hardware no sean descartados por Snort.
3. **Tráfico Loopback (`127.0.0.1`) y auto-conexiones a `<IP_LOCAL>`:** En Windows, las conexiones desde el propio host hacia `127.0.0.1` o hacia su propia IP circulan por `\Device\NPF_Loopback` y no atraviesan la NIC física. Se prioriza el adaptador físico en el servicio continuo para evitar ruido constante de `decoy_dns.js` / `doh-tor-bridge.js` y evitar contención sobre `alert.ids`. Para inspeccionar loopback puntualmente:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. **Modo Promiscuo en Wi-Fi (802.11 Managed Mode):** Con Npcap sobre Wi-Fi (`Dot11Support=0`), Snort captura tráfico real de terceros en **multicast/broadcast/capa 2** de la LAN (verificado con tramas mDNS IPv4/IPv6 de otros equipos de la red local hacia `224.0.0.251:5353` / `ff02::fb:5353`). En Wi-Fi en modo infraestructura sin *Monitor Mode* ni cable Ethernet, el firmware 802.11 descarta unicast dirigido exclusivamente a otras MACs de la LAN.
5. **Interacción con Windows Firewall (WFP) y AdGuard Home:**
   - Las reglas `AdGuard_Block_Outbound_DNS_UDP/TCP` bloquean consultas DNS salientes en capa WFP antes de llegar al driver LWF de Npcap; Snort actúa como segunda capa detectora si el firewall fuese deshabilitado o eludido.
   - AdGuard Home bloquea dominios configurados devolviendo `0.0.0.0` en DNS (`127.0.0.1:53`); si un cliente intenta conexión HTTP/HTTPS directa por IP con `Host` o SNI monitorizado, Snort la detecta incluso con `GoodbyeDPI` activo.


6. **Multicast local en `HOME_NET` (2.2.7):** `HOME_NET` incluye `224.0.0.0/4` además de la LAN y `127.0.0.1/32`. Así el SSDP/UPnP y mDNS de la LAN no coinciden con `!$HOME_NET` y dejan de marcar alertas «hacia Internet» (regla `1000100`); el tráfico multicast sospechoso sigue cubierto por las reglas específicas.

---

## 5. Resumen de Reglas en `config/local.rules` (76 reglas)

| SID | Protocolo / Flujo | Descripción / Mensaje |
| :--- | :--- | :--- |
| `1000001`–`1000009` | TCP `[80,8080]` (`http_header`), UDP `53` y TLS SNI `443` (`1000006`–`1000009`) | Acceso a `facebook` (HTTP/SNI/DNS) y dominios monitorizados (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) y ping externo |
| `1000020`–`1000028` | TCP -> `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, Payload `Nmap`) y barridos LAN |
| `1000030` | TCP -> `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP -> `$LOCAL_IP 3389` | `"Intento de conexión RDP"` (solo hacia la máquina protegida) |
| `1000050`–`1000051` | UDP/TCP `$HOME_NET -> ![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000072` | UDP `[53,5353,5355,137]` / TCP `[80,8080]` | `"Posible ataque WPAD"`: `1000070` `content:"wpad"` (UDP), `1000071` `content:"wpad"; http_header` (TCP) y `1000072` `content:"/wpad.dat"; http_uri` (TCP) |
| `1000080`–`1000081` | TCP | Fuga DoT (`853`) fuera de Tor e intento externo a puertos internos Fortress (`3000,5335,5336,5350,9050,9051`) |
| `1000090`–`1000094` | TCP/ICMP -> `$LOCAL_IP` | Fuerza bruta SSH (`22`) y RDP (`3389`) con 6 SYN/60 s, escaneo de puertos comunes (8/5 s), barrido SYN (25/10 s) y flood ICMP (20/5 s), con `detection_filter` |
| `1000095`–`1000099`, `1000104` | TCP `!$HOME_NET -> $LOCAL_IP` y `$HOME_NET -> !$HOME_NET` | Acceso remoto desde fuera de la LAN (`21,22,23,445,3389`) y salidas Telnet (`23`), FTP (`21`), SMB (`445`), RDP (`3389`) y VNC (`5900`) hacia Internet |
| `1000100`–`1000103` | UDP `1900`, TCP backdoor, ICMP | SSDP/UPnP hacia Internet (excluye el multicast local), conexiones a puertos de backdoor/C2 (`1337,4444,4445,6667,31337`), entrada desde Internet a esos puertos y exfiltración ICMP (`dsize:>100`) |
| `1000105`–`1000112` | TCP `[80,8080]` (`http_header` / `http_uri`) | User-Agents `curl`, `wget`, PowerShell, `python-requests` y `Go-http-client`; descargas `.exe`, `.ps1` y `.bat` por HTTP |
| `1000113` | UDP `$HOME_NET -> !$HOME_NET 853` | Posible fuga DNS-over-QUIC (`853/UDP`) fuera de Tor |
| `1000114`–`1000117` | TCP/UDP `443` hacia IPs DoH y SNI TLS | Fuga DoH directa TCP/UDP `443` (Cloudflare/Google/Quad9/OpenDNS) y por SNI (`dns.google`, `cloudflare-dns.com`, NextDNS, AdGuard, OpenDNS) |
| `1000118`–`1000120` | UDP/TCP `53` | Consulta DNS UDP sobredimensionada (`dsize:>200`, tunneling), ráfaga DNS TCP externa (10/30 s) y posible fuga `.onion` fuera de Tor |
| `1000121`–`1000123` | TCP C2 / IRC | Conexiones salientes/entrantes a puertos habituales de C2 (`50050,50051,4443,8444,9999` — Cobalt Strike/Sliver) y canal IRC C2 (`NICK`/`JOIN`/`PRIVMSG`) |
| `1000124`–`1000127` | TCP LAN/Externo | Movimiento lateral WinRM (`5985/5986`), WMI/RPC (`135`), barrido/fuerza bruta SMB (`445`, 6/30 s) y acceso externo a Kerberos/LDAP (`88,389,636`) |
| `1000128`–`1000133` | TCP `[80,8080]` / UDP `123` | LOLBins HTTP (`CertUtil`, `Microsoft BITS`, stagers `.hta`/`.vbs`/`.vbe`/`.jse`/`.wsf`), descargas `.dll`/`.msi` por HTTP y ráfaga NTP (`15/60 s`) |

---

## 6. Resultados de Validación

| # | Prueba Obligatoria | Resultado | Evidencia Observada |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` y `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 interfaces NPF listadas (adaptador físico + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `76 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | Regla ICMP (`ping` a puerta de enlace) | **PASS** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` registrado en `C:\Snort\log\alert.ids` |
| 3b | Reglas Nmap (SYN, FIN, XMAS, NULL, Payload) y SSH `:22` | **PASS** | `SID 1000020`, `1000030` disparados por socket TCP en `\Device\NPF_Loopback`; `SID 1000020`–`1000027`, `1000030`, `1000081` disparados en el adaptador físico (`alert.ids`) mediante tramas L2 con `wpcap.dll` |
| 3c | Regla RDP (`:3389`) | **PASS** | `SID 1000040`: `"Intento de conexión RDP"` disparada por socket TCP hacia `$LOCAL_IP:3389` capturado en `\Device\NPF_Loopback` (las conexiones al propio host no cruzan la NIC física) |
| 3d | Dominios monitorizados (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` disparados vía HTTP TCP `:80` y `SID 1000002` (DNS UDP `:53`) en Loopback |
| 3e | Fuga DNS (`:53`) y DoT (`:853`) | **PASS** | Firewall WFP bloquea socket UDP `:53` saliente antes de llegar al adaptador físico; `SID 1000050`, `1000051` y `1000080` verificados en `alert.ids` vía `wpcap.dll` |
| 3f | Descubrimiento local y WPAD | **PASS** | `SID 1000060` (mDNS pasivo LAN), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` (WPAD UDP), `SID 1000071` (WPAD `Host: wpad` en `http_header`) y `SID 1000072` (WPAD `/wpad.dat` en `http_uri`) registrados en `alert.ids` |
| 4 | Modo promiscuo / tráfico ajeno LAN | **PASS (límite 802.11)** | Tramas multicast mDNS IPv4/IPv6 de terceros capturadas pasivamente; unicast 802.11 entre terceros limitado por firmware Wi-Fi sin Monitor Mode |
| 5 | `C:\Snort\log\alert.ids` y rotación | **PASS** | `alert.ids` activo y creciendo durante las pruebas; `snort-logrotate.ps1` (`ExitCode: 0`) y archivo comprimido `C:\Snort\log\archive\alert-*.ids.zip` verificado |
| 6 | Servicio Windows persistente y Watchdog | **PASS** | `SnortIDS` (`Automatic`, `Running`); tras `Stop-Service SnortIDS -Force`, `watchdog.ps1` lo recuperó en **4 s** y registró `SNORT_RESTART`; `integrity-check.ps1 -Verify` OK (`49` ficheros) |
| 7 | Notificaciones push seguras (`ntfy`) | **PASS** | Prueba manual (`snort-notify.ps1 -Test`) y alertas reales entregadas vía `tor-socks5` (con respaldo HTTPS directo); ráfagas limitadas a 6 envíos/`15 s` y `20 s`/`60 s` por SID; IPs internas sanitizadas (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Convivencia con The Fortress y latencia | **PASS** | `test_fortress.ps1` **28/28 OK** y `verify_snort.ps1` **28/28 OK**; `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running`; DNS local `40 ms` (sin caché) / `1 ms` (caché); salida Tor `223 ms` |

> **Nota sobre repeticiones:** `C:\Snort\etc\threshold.conf` (`extras/snort/threshold.append`) limita cada SID por origen entre 60 y 300 s. Si se ejecuta `verify_snort.ps1` otra vez dentro de esa ventana, algunos SID no se registran y el check muestra AVISO; espera 5 minutos o reinicia `SnortIDS` para una pasada limpia.

---

## 7. Gestión del Canal Seguro ntfy y Rotación de Topic

El topic aleatorio de alta entropía (`fortress-snort-<32 hex>`) está cifrado con **DPAPI (`LocalMachine`)** en `C:\Snort\etc\notify.env` y nunca se escribe en logs ni código fuente.

- **Consultar la URL de suscripción actual** (solo Administrador, para añadir el canal en la app móvil `ntfy`):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Rotar el topic criptográficamente** (genera uno nuevo de 128 bits, re-cifra `notify.env` y reinicia el watcher):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Enviar prueba manual:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Gestor de Snort (`GESTOR_SNORT.cmd` / `snort-manager.ps1`)

Programa de consola con menú para operar Snort sin recordar comandos. El lanzador `GESTOR_SNORT.cmd` pide elevación (UAC) y abre `snort-manager.ps1`. También admite modo directo para automatización:

```powershell
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 1
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 2 -Lineas 30
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 3 -Sid 1000090
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 10
```

| Opción | Función | Detalle |
| :---: | :--- | :--- |
| 1 | Estado general | Servicios, proceso `snort.exe` (PID, uptime, CPU, memoria), `alert.ids`, alertas de 24 h, tareas, watchdog, notificaciones, rotación y configuración |
| 2 | Alertas | Resumen por SID (top 15) y últimas N alertas con hora, SID, protocolo y origen → destino; filtro `-Sid` y `-Lineas` |
| 3 | Reglas y filtros | Las 76 reglas (SID, revisión, protocolo, mensaje), los `event_filter` en `threshold.conf` y búsqueda de una regla por SID |
| 4 | Configuración | Variables de red, `checksum_mode`, `logdir`, `detection`, includes, 17 preprocesadores, servicio y ficheros clave |
| 5 | Verificación | Ejecuta `verify_snort.ps1` (completa, sin ntfy, sin Loopback o con `-TestRecovery`) |
| 6 | Servicio | Ver estado, iniciar, detener o reiniciar `SnortIDS` |
| 7 | Rotación | Estado de `alert.ids`, archivos en `log\archive` y capturas `snort.log.*`; ejecuta `snort-logrotate.ps1 -Force` |
| 8 | Notificaciones | Estado del watcher, últimas líneas del registro, push de prueba, ver topic o rotar topic |
| 9 | Integridad | `integrity-check.ps1 -Verify` y/o `test_fortress.ps1` |
| 10 | Informe | Genera `C:\Snort\log\informe-snort-<fecha>.txt` con estado, alertas, reglas, filtros, configuración, tareas y notificaciones |
| 11 | Tareas | Tareas `Snort_*` y `AdGuardHome_Fortress_*` con estado, última ejecución, resultado y próxima ejecución |
| 12 | Ayuda | Guía detallada de opciones, ficheros, reglas, filtros y solución de problemas |

> El gestor solo lee estado y alertas en las opciones informativas. Las opciones 5–10 ejecutan acciones reales (verificación, servicio, rotación, push ntfy, integridad e informe). Si repites la verificación antes de 5 minutos, los `event_filter` pueden dar AVISOS.

---

## 9. Reversión Completa

Para desinstalar la integración de Snort limpiamente (servicios, tareas, proceso watcher, entradas de `PATH` añadidas, carpeta `C:\Snort` y restaurar `watchdog.ps1` + `fortress.manifest.json` originales) sin tocar `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` ni `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

## Actualización v2.2.9

- `scripts/snort-notify.ps1` es fail-closed con `SNORT_NTFY_VIA_TOR=1` (sin fallback directo salvo `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`), con reintento por Tor, credencial SOCKS rotativa y backoff de 60 s.
- `scripts/snort-logrotate.ps1` purga logs NSSM (conserva 10) y rota `snort-notify.log`; `scripts/snort-health.ps1` y `scripts/watchdog.ps1` comparten el mutex `Global\FortressSnortService`.
- Reglas `1000103` (`dsize:>512`) y `1000110`–`1000112` (`pcre` acotado a extensión real) validadas con `snort -T`; `extras/snort/*.ps1` son wrappers de `scripts/`; `verify_snort.ps1` y `snort-manager.ps1` coinciden con `jpscalero/snort-fortress` v1.1.0.

## Actualización v2.2.10

- **`snort-notify.ps1`**: ACL del fichero temporal `.curlcfg` con SIDs válidos (`S-1-5-18`, `S-1-5-32-544` y `S-1-5-19`); se crea vacío, se blinda con `icacls` verificado por `$LASTEXITCODE` y solo entonces se escriben URL/token. El fichero se borra en `finally`.
- **`VER_SNORT.exe`**: el visor WinForms de `jpscalero/snort-fortress` v1.1.0 (sin firma Authenticode y con `FileVersion 0.0.0.0`) no se despliega en `C:\Snort` en modo conjunto; se retiró y se conserva en respaldo externo. Usa `COMPROBAR_SNORT.cmd` o `GESTOR_SNORT.cmd`; si quieres el visor, descárgalo del release de `snort-fortress`.
- **Alertas legítimas**: `1000060` (mDNS IPv4/IPv6 de vecinos como `.93`, `.108`, `.115` o link-local `fe80::...`), `1000061`/`1000062`/`1000070` durante `verify_snort.ps1` (sondas de prueba desde `.247` a la puerta de enlace) y `1000105` (User-Agent `curl` en pruebas) son detecciones esperadas y no fallos del IDS. El host no emite LLMNR/NBT-NS/mDNS: `EnableMulticast=0`, `AutoDetect=0`, `NetbiosOptions=2` en adaptadores activos y `Dnscache\Parameters\EnableMDNS=0`.
- **Paridad:** `.gitattributes` fija `*.ps1`, `*.cmd` y `*.rules` en CRLF; `snort-notify.ps1`, `snort-health.ps1`, `snort-logrotate.ps1`, `snort-manager.ps1`, `verify_snort.ps1`, `revert_snort.ps1`, `COMPROBAR_SNORT.cmd`, `GESTOR_SNORT.cmd` y `rules\local.rules` tienen SHA-256 idéntico al repositorio.

## Actualización v3.0.0 — 76 Reglas, Correlación XDR y Hoja de Ruta Snort 3 / Suricata

- **+20 reglas nuevas (`SID 1000114`–`1000133`) validadas con `snort -T`:** detección pasiva de bypass DoH TCP/UDP `443` y SNI, DNS tunneling UDP/TCP, fuga `.onion`, puertos C2 modernos (Cobalt Strike/Sliver/IRC), movimiento lateral WinRM/WMI/SMB/Kerberos, LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) y ráfagas NTP, con `event_filter` dedicados en `extras/snort/threshold.append`.
- **Integración con Fortress XDR v4.5.2:** `fortress-xdr/src/xdr_snort.py` ingiere `C:\Snort\log\alert.ids` en tiempo real y correlaciona alertas NIDS con eventos Sysmon, JA4 y DNS en el grafo de Kill Chains.
- **Purga de ACEs residuales en ACL por ámbitos:** `Set-FortressPathAcl` en `scripts/fortress-health.ps1` elimina también cualquier SID explícito residual (`S-1-5-21-...`) antes de ejecutar `Assert-FortressSnortAcl`.
- **Evolución documentada (Issues `#20`–`#24`):** batería PCAP offline en CI, pipeline bidireccional Snort ↔ XDR ↔ AdGuard, actualizador comunitario vía Tor, coexistencia **Snort 3 Win64 Npcap** y **Suricata 7/8 (Linux/Gateway) con JA4 nativo + EVE JSON**.
