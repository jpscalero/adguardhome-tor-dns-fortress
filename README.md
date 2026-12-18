# 🛡️ AdGuard Home + Tor DNS Privacy Fortress

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Empieza por aquí:** si es tu primera vez, usa [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): descarga AdGuard Home, Tor y GoodbyeDPI con verificación SHA-256, crea tu usuario del panel sin exponer contraseñas en la línea de comandos y aplica la fortaleza en un solo paso. Guía: [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.md).

> **Versión actual: 2.2.9** — auditoría completa: instalador con verificación SHA-256 y Authenticode obligatoria y secretos sin argumentos CLI, notificaciones Snort fail-closed por defecto vía Tor (sin fuga silenciosa de IP a `ntfy`), failsafe DNS con sonda UDP real y tolerancia a circuitos Tor lentos, reglas Snort afinadas (55 reglas), rotación de logs NSSM y mutex compartido watchdog/`Snort_Health`, cobertura documental en **12 idiomas** y CI con BOM, PSSA, enlaces e i18n. Mantiene la 2.2.8 (autoelevación de `test_fortress.ps1`), la 2.2.7 (**55 reglas locales** y **gestor de Snort** con 12 opciones) y la instalación en un paso con **`INSTALAR-TODO.cmd`**. Sobre la base de `2.2.2` y el [Roadmap 2.2.4 → 5.0.0](docs/ROADMAP-5.0.0.md).

> [!IMPORTANT]
> **Dos releases independientes.** El DNS (AdGuard Home + Tor + Unbound + GoodbyeDPI) se publica en este repositorio; **Snort IDS** tiene repositorio y release propios: [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress). Snort funciona **solo** (modo autónomo, sin AdGuard/Tor/GoodbyeDPI) o **junto a The Fortress** (modo conjunto, con ntfy vía Tor); el modo se detecta automáticamente. Aquí Snort sigue integrado en `INSTALAR-TODO.cmd` y en el release de Fortaleza DNS.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Arquitectura de Máxima Privacidad y Evasión Anti-Censura para Windows 11 / 10:**  
> Servidor DNS local **AdGuard Home** ultra-blindado, canalizado al 100% a través de **Tor SOCKS5**, con evasión **GoodbyeDPI**, centinela **IA en tiempo real**, **generador de tráfico señuelo** y **watchdog autorreparable**.

> [!TIP]
> 🔰 **¿Nunca has usado GitHub ni PowerShell?**
>
> Sigue la **[Guía de instalación fácil para principiantes](docs/INSTALACION-FACIL.md)**.
> Descarga el ZIP, descomprímelo donde quieras y haz doble clic en
> `INSTALAR-TODO.cmd`. Descarga AdGuard Home, Tor y GoodbyeDPI, crea tu usuario
> del panel y lo deja todo funcionando. Snort es opcional. No hace falta saber
> programar.

---

## 🏛️ Diagrama de Arquitectura

> 📖 *Para el modelo de amenazas detallado y el diseño formal de seguridad, consulta [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) y la [Wiki Oficial](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos).*

```mermaid
flowchart TD
    subgraph Host ["💻 Host Local (Windows 11)"]
        Browser["🌐 Navegador (Brave / Chrome / Firefox)"]
        Decoy["🎲 Decoy DNS Noise (decoy_dns.js)"]
        Apps["📦 Aplicaciones del Sistema"]
        
        Browser -->|Petición DNS UDP 0ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Tráfico Señuelo Jitter| AGH
        Apps -->|Petición DNS UDP 0ms| AGH

        subgraph LocalDefense ["🧠 Módulos de Defensa Local"]
            Centinela["🤖 Centinela AI (ai_dns_guard.js)<br/>• Análisis de Entropía DGA<br/>• Detección de Beacons C2"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Escaneos Nmap, SSH, RDP<br/>• Fugas DNS/DoT, WPAD, mDNS"]
            Watchdog["🐕 Self-Healing Watchdog (watchdog.ps1)<br/>• Supervisión de Servicios y SnortIDS<br/>• Arbitraje Puerto 53"]
            Cache["⚡ RAM Optimistic Cache (32MB / 100k+ dominios)"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Supervisa y Repara| AGH
        Watchdog -.->|Supervisa y Repara| TorProxy
        Watchdog -.->|Supervisa y Repara| GDPI
        Watchdog -.->|Supervisa y Repara| Snort
        Snort -->|Alertas DPAPI vía SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Capa Anti-Inspección (GoodbyeDPI)"]
        GDPI["⚡ WinDivert Driver<br/>• TCP Segmentation<br/>• Fake Host Header<br/>• SNI Obfuscation"]
    end

    subgraph AnonymityLayer ["🧅 Capa de Anonimización (Tor)"]
        DoHBridge["🔌 Puente DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Tor Service (127.0.0.1:9050 SOCKS5)"]
        OnionDNS["🧅 Tor DNS Resolver (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Red Externa (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 primario + Cloudflare respaldo vía Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare fallback)<br/>• EDNS0 Padding + DNSSEC validado"]
        OnionNet["🧅 Red Tor (.onion Hidden Services)"]
    end

    AGH -->|DNS loopback 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Consultas .onion| OnionDNS
    TorProxy -->|Túnel 3 Saltos Cifrados| Resolvers
    OnionDNS --> OnionNet
```

---

## ✨ Características Principales

| Módulo | Función y Beneficio |
| :--- | :--- |
| **🧅 Túnel Tor SOCKS5 Integral** | AdGuard Home no habla con Internet: usa el DNSPort de Tor `127.0.0.1:5350` (recomendado) o el puente local `127.0.0.1:5336` como upstream. Tu ISP no ve los dominios ni el resolutor. |
| **📈 Analizador en tiempo real** | `fortress-analyzer.ps1` revisa cada minuto servicios, DNS UDP/TCP, Tor, adaptadores, reglas anti-fuga, CPU/RAM/disco y fugas directas. Repara servicios, DNS, firewall y upstream; tras dos fallos reinicia AdGuard. Estado en `data/analyzer-state.json` y eventos en `data/analyzer-events.jsonl`. |
| **🌍 DoH Quad9 + Cloudflare vía Tor** | El puente usa Quad9 primario (`9.9.9.9`/`149.112.112.112`) con respaldo Cloudflare (`1.1.1.1`/`1.0.0.1`), valida el certificado TLS, añade *EDNS0 Padding* RFC 8467 y reenvía el bit DO (configurable con `DOH_UPSTREAMS`). |
| **⚡ Caché Optimista de Alta Velocidad** | 32 MB de RAM para más de 100.000 dominios. Respuestas instantáneas en 0 ms para dominios recurrentes, refrescando en segundo plano sin latencia de usuario. |
| **🛡️ Evasión de DPI (GoodbyeDPI)** | Segmentación a nivel de kernel de paquetes TCP y ofuscación de SNI para eludir firewalls gubernamentales, inspección profunda del ISP y censura. |
| **🛠️ Solución Nativa Puerto 53 Windows 11** | Incluye el script de arbitraje que neutraliza el secuestro de `0.0.0.0:53 UDP` por el servicio `SharedAccess` (ICS / Hyper-V Default Switch). |
| **🤖 Centinela AI en Tiempo Real** | Script Node.js que analiza el query log en vivo, calcula entropía de Shannon (detección de malware DGA) y vigila balizas C2 periódicas. |
| **🎲 Generador de Tráfico Señuelo (Decoy)** | Inyecta ruido estadístico y consultas aleatorias con jitter a sitios neutrales y académicos para romper el perfilado de hábitos de navegación. |
| **🐕 Watchdog Autorreparable** | Servicio supervisor en segundo plano que vigila el estado de Tor, AdGuard Home y GoodbyeDPI, reiniciándolos automáticamente ante fallos. |
| **🌱 Resolutor recursivo propio (Unbound)** | Perfil `privacy`: resuelve desde la raíz con validación DNSSEC local, sin delegar en Quad9/Cloudflare. Ningún tercero ve el patrón de consultas. |
| **🔐 Capa anti-manipulación** | ACL de solo lectura, recuperación automática de servicios, watchdog con repetición cada 5 min, guardián cada 10 min y manifiesto SHA256 de los scripts. |
| **🕵️ Privacidad del navegador** | Firefox con fingerprint uniforme (zona horaria UTC, idioma en-US) y cookies aisladas; Chrome/Edge sin cookies de terceros ni WebRTC directo. |
| **🔗 Endurecimiento de protocolos locales** | Desactiva LLMNR, NetBIOS sobre TCP/IP, WPAD y SMBv1 (servidor y cliente), cerrando el envenenamiento de nombres y el relevo NTLM en la LAN. Reversible con `-Undo`. |
| **🪟 Perfiles por edición de Windows** | Detecta Home, Pro, Education o Enterprise y aplica solo el hardening que esa edición soporta, sin romper el núcleo DNS/Tor. |
| **🔎 Snort 2.9.x Win64 IDS (opcional)** | Inspección pasiva de red en `C:\Snort` vía Npcap coexistiendo con WinDivert (`scripts/setup-snort.ps1`), **55 reglas locales** (`config/local.rules`), push `ntfy` cifrado vía Tor (`scripts/snort-notify.ps1`), gestor de consola (`GESTOR_SNORT.cmd`), comprobador en 1 clic (`COMPROBAR_SNORT.cmd`) y reversión (`revert_snort.ps1`). También como proyecto y release independientes: [Snort Fortress](https://github.com/jpscalero/snort-fortress) (modos autónomo y conjunto). |

---

## 🪟 Compatibilidad por edición de Windows y Ethernet

El instalador detecta la edición real del sistema y adapta el hardening:

| Edición | Perfil | Qué añade sobre el núcleo |
|---|---|---|
| **Home** | Básico | Solo el núcleo DNS/Tor/firewall/failsafe/watchdog. |
| **Pro** | Avanzado | Registro de firewall, registro DNS Client, auditoría Defender (ASR/NP/CFA), App Control, BitLocker e Hyper-V/Sandbox en lectura. |
| **Education** | Educación | Todo lo de Pro más AppLocker, Credential Guard y Application Guard en lectura. |
| **Enterprise** | Empresa | Todo lo de Education más el informe consolidado `edition-hardening.report.json`. |

La edición real manda: un equipo Home no puede ejecutar módulos de Pro,
Education o Enterprise, y Pro no puede ejecutar los de Education/Enterprise, ni
siquiera forzando `-Edition` a mano (el perfil se recorta y se avisa).

**¿Funciona por Ethernet y Wi-Fi?** Sí. El instalador y el failsafe fijan
IPv4 `127.0.0.1` en todos los adaptadores no-loopback con IP, incluidas Wi-Fi,
virtuales y desconectados. IPv6 `::1` se aplica además cuando la pila IPv6 está
habilitada; en este equipo está deshabilitada por política
(`DisabledComponents=255`), así que no hay dirección IPv6 que configurar y no
hay fuga por ese protocolo. El firewall bloquea por puerto (no por interfaz) y
AdGuard/Tor escuchan en loopback. Revisa los casos especiales
como VPN que impongan su DNS, redes IPv6-only o portales cautivos. La matriz
completa, los comandos de comprobación y esos casos están en
**[docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.md)** y el cambio de DNS
IPv4/IPv6 en **[docs/DNS-ALL-INTERFACES-2026-11-28.md](docs/DNS-ALL-INTERFACES-2026-11-28.md)**.

---

## 🚀 Despliegue Rápido (1-Click)

> 🔰 **¿Es tu primera vez?** Usa la **[Guía de instalación fácil](docs/INSTALACION-FACIL.md)**.
> Descarga el ZIP, descomprímelo donde quieras y haz doble clic en
> `INSTALAR-TODO.cmd`. El instalador descarga AdGuard Home, Tor y GoodbyeDPI,
> crea tu usuario del panel y lo deja todo funcionando. Snort es opcional.

### Instalación en un paso (recomendada, Windows)

1. Descarga el repositorio con **Code → Download ZIP** y descomprímelo.
2. Haz doble clic en `INSTALAR-TODO.cmd` y acepta el aviso de Windows.
3. Espera. Al final verás el panel, el usuario `admin` y la ruta del archivo
   con la contraseña (`C:\AdGuardHome\PANEL-CREDENCIALES.txt`).

El instalador descarga los programas desde sus páginas oficiales, completa el
asistente de AdGuard Home por API (sin navegador) y pregunta si quieres Snort.
La contraseña no se escribe nunca en los registros de instalación.

### Instalación manual (avanzada)

1. Instala AdGuard Home en `C:\AdGuardHome` y crea tu usuario en su asistente.
2. Descomprime Tor en `C:\Tor` y, opcionalmente, GoodbyeDPI en `C:\GoodbyeDPI`.
3. Haz doble clic en `INSTALAR.cmd` y sigue las instrucciones.

Para comprobar el estado en cualquier momento, doble clic en `COMPROBAR.cmd`.
Para deshacer los cambios, doble clic en `DESINSTALAR.cmd`.

### Prerrequisitos
1. **Windows 11 o 10 (64-bit)** con PowerShell 5.1 o PowerShell 7+.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) instalado o descomprimido en `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) instalado como servicio (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) instalado como servicio (`service_install_russia_blacklist.cmd` o similar).
5. [Node.js](https://nodejs.org/) (opcional pero recomendado para el Centinela AI y el Tráfico Señuelo).

### Instalación Automatizada

> **En un equipo nuevo**, usa `INSTALAR.cmd` (o la guía fácil): este instalador
> avanzado asume que AdGuard Home ya tiene un administrador creado en su
> asistente y no genera el hash de la contraseña por sí solo.

Abre una consola de PowerShell como **Administrador** y ejecuta:

```powershell
# Clonar o descargar el repositorio
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Ejecutar el instalador automatizado
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

El instalador:
* Neutraliza el secuestro del puerto 53 en Windows 11.
* Asigna AdGuard Home exclusivamente a `127.0.0.1:53` (y `::1:53` si IPv6 está habilitado).
* Copia la plantilla de configuración blindada `AdGuardHome.template.yaml` si no existe una configuración previa.
* Configura todos los adaptadores no-loopback con IP hacia `127.0.0.1`; añade `::1` solo si la pila IPv6 está habilitada.
* Detecta Windows Home/Pro/Education/Enterprise y aplica el hardening que permite cada edición.
* Aplica el perfil DNS elegido (`-Profile tor|speed|censorship|privacy`); `tor` registra el puente DoH/Tor y `privacy` despliega Unbound recursivo.
* Uniforma el fingerprint del navegador y aísla cookies (`harden-browser-privacy.ps1`).
* Desactiva LLMNR, NetBIOS sobre TCP/IP, WPAD y SMBv1 (`harden-network-protocols.ps1`).
* Blinda scripts, servicios y tareas contra manipulación (`protect-fortress.ps1`).
* Registra el Watchdog con repetición cada 5 minutos, el analizador cada minuto y su guardián cada 10.
* Ejecuta la suite de verificación de 28 comprobaciones (y opcionalmente integra Snort IDS con `-IncludeSnort` o `scripts\setup-snort.ps1`).

Perfil recursivo propio (opcional, recomendado para máxima privacidad):

```powershell
# El ZIP oficial de Unbound se descarga aparte y se verifica su SHA256
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Volver al perfil DoH sobre Tor (puente local 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

El instalador también acepta `-Profile tor|speed|privacy|censorship`; si eliges
`privacy` sin haber desplegado Unbound, avisa y usa `tor`.

---

## 🧪 Comprobación y Diagnóstico

Para verificar en cualquier momento que la fortaleza está funcionando al 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Salida esperada:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Avanzado
   Hardening de edicion: 7 modulo(s), 0 aviso(s)

[1] Puerto 53 UDP vinculado exclusivamente a AdGuard Home... OK
[2] Túnel Tor SOCKS5 en escucha y salida anónima (127.0.0.1:9050)... OK
[3] Puerto DNS nativo de Tor en escucha (UDP 127.0.0.1:5350)... OK
[4] Resolución DNS local en 127.0.0.1:53 (github.com)... (159ms) OK
[5] Resolución nativa de dominios Tor .onion (Virtual IP 10.x.x.x)... OK
[6] Bloqueo activo de telemetría y dominios de riesgo (NXDOMAIN)... OK
[7] Servicio GoodbyeDPI (Anti-DPI / WinDivert)... OK
[8] Centinela AI de detección DGA/C2 (ai_dns_guard.js)... OK
[9] Generador de tráfico señuelo anti-fingerprinting (decoy_dns.js)... OK
[10] Neutralización de secuestro de puerto 53 (SharedAccess/ICS)... OK
[11] Permisos de config\.env restringidos (sin Usuarios/AppContainer)... OK
[12] Reglas anti-fuga DoT 853 y mDNS 5353 activas... OK
[13] Heartbeat del watchdog reciente (< 120 s)... OK
[14] Tarea programada del failsafe registrada... OK
[15] DoH del navegador desactivado por politica (Chrome/Edge)... OK
[16] Integridad del binario de AdGuardHome (hash registrado)... OK
[17] DNS real de Windows apunta a la fortaleza en IPv4 (IPv6 ::1 si está habilitado)... OK
[18] Perfil DNS activo (puente DoH/Tor o Unbound)... OK
[19] Watchdog con repeticion y guardian anti-manipulacion registrados... OK
[20] Directorio protegido y servicios con recuperacion automatica... OK
[21] Integridad de scripts y puertos sensibles cerrados al exterior... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 desactivados (red local)... OK
[23] Upstream DNS seguro y AdGuard sin conexiones DNS directas... OK
[24] Perfil privacy sin resolutor de terceros en la ruta... OK
[25] Alertas externas opt-in (ntfy/Telegram) sin datos de consultas... OK
[26] Tor con salida directa o puentes obfs4/snowflake... OK
[27] Rotacion de upstreams verificada sin deriva... OK
[28] Endurecimiento v2.2 (ControlPort con auth, DoQ 853/UDP, IPs DoH)... OK

==========================================================
   ✅ TODAS LAS PRUEBAS SUPERADAS (28/28): FORTALEZA 100% ACTIVA
==========================================================
```

Para comprobar también **Snort IDS** en 1 clic: doble clic en `COMPROBAR_SNORT.cmd` (o `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

Para gestionar Snort con un menú guiado (estado, alertas, reglas, configuración, verificación, servicio, rotación, notificaciones, integridad, informe y tareas): doble clic en `GESTOR_SNORT.cmd` (o `powershell -ExecutionPolicy Bypass -File snort-manager.ps1 -Opcion 1`).

Para verificar de forma independiente (sin confiar solo en los scripts propios) que no hay fugas, bloqueos simulados ni caché engañosa —pruebas negativas contra `8.8.8.8`/`853`, DNSSEC roto `dnssec-failed.org`, IP real de salida Tor, `alert.ids` en vivo e integridad SHA-256—, consulta [docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.md).

---

## 📈 Analizador en tiempo real

El instalador registra `AdGuardHome_Fortress_Analyzer`, que ejecuta un ciclo
cada minuto. El analizador comprueba los servicios `AdGuardHome`, `tor` y
`GoodbyeDPI`, el DNS real por UDP y TCP, el DNSPort 5350, el puente 5336 solo
si el YAML lo usa, los adaptadores, las reglas anti-fuga, el heartbeat, la CPU,
la RAM y el disco. Si algo falla, arranca servicios, reaplica `127.0.0.1`,
reactiva reglas y, si el puente configurado no responde pero 5350 sí, cambia el
upstream a `127.0.0.1:5350`. Tras dos fallos de DNS reinicia AdGuard con
enfriamiento.

```powershell
# Una pasada manual (la tarea ya lo hace cada minuto)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Estado, eventos y log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Las alertas se registran en `data/analyzer-events.jsonl` y en `analyzer.log`;
de forma opcional (opt-in) puedes activar avisos externos por `ntfy` o Telegram.
Detalles y límites en [docs/ANALYZER.md](docs/ANALYZER.md).

## 🔎 Novedades de la 2.2.4 — instalación en un paso para principiantes

- **`INSTALAR-TODO.cmd` (`scripts/instalar-todo.ps1`)**: un doble clic descarga AdGuard Home, Tor Expert Bundle y GoodbyeDPI desde sus páginas oficiales, completa el asistente de AdGuard Home por API, aplica la fortaleza, instala los servicios y comprueba el resultado. Snort es opcional y se pregunta al final.
- **Descargas y credenciales automáticas (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: descarga y extrae los componentes de forma idempotente (`-SoloLista`, `-Force`) y crea el usuario y la contraseña del panel por `/control/install/configure`, sin navegador.
- **Contraseña fuera de los registros**: `instalar-todo.log` ya no contiene la contraseña del panel. Solo se guarda en `C:\AdGuardHome\PANEL-CREDENCIALES.txt` y en `config\.env`.
- **`LEEME-PRIMERO.txt`** con los 4 pasos de instalación dentro del paquete.

## 🔎 Novedades de la 2.2.8 — `test_fortress.ps1` sin Administrador

- **Autoelevación del test (`scripts/test_fortress.ps1`)**: si no se ejecuta como Administrador, se relanza en una ventana elevada con UAC (`-NoExit` para conservar el resultado) y termina con código 1; si se cancela el UAC, explica cómo ejecutarlo (`COMPROBAR.cmd` o PowerShell como Administrador).
- **Sin fallos falsos por permisos**: antes, la ACL de `C:\AdGuardHome` provocaba «Acceso denegado» en los checks 14, 16, 20, 21 y 23 (21/28) aunque el equipo estuviera correcto. El check 16 usa `$env:FORTRESS_DIR` (por defecto `C:\AdGuardHome`) y `Test-Path -LiteralPath ... -ErrorAction SilentlyContinue`.
- **Verificado**: `test_fortress.ps1` 28/28 en elevado, `integrity-check.ps1 -Verify` 49 ficheros sin cambios y manifiesto regenerado (`-Create`). Detalle en `CHANGELOG.md` y en el hallazgo H8 de `AUDITORIA.md`.

## 🔎 Novedades de la 2.2.7 — Snort más fuerte y gestor completo

- **55 reglas locales (`config/local.rules`, `extras/snort/local.rules`)**: 23 reglas nuevas (`SID 1000090`–`1000112`) contra fuerza bruta SSH/RDP, escaneos y flood ICMP, acceso remoto desde fuera de la LAN, salidas Telnet/FTP/SMB/RDP/VNC/SSDP a Internet, puertos de backdoor/C2 (`1337, 4444, 4445, 6667, 31337`), exfiltración por ICMP grande, user-agents (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) y descargas `.exe`/`.ps1`/`.bat` por HTTP.
- **Menos falsos positivos**: `HOME_NET` incluye el multicast local `224.0.0.0/4`; el SSDP/UPnP de la LAN (`239.255.255.250:1900`) deja de marcar `1000100`. Todos los SID nuevos tienen `event_filter` por origen (60 o 120 s).
- **Gestor de Snort (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: programa de consola con 12 opciones (estado, alertas, reglas y búsqueda por SID, configuración, verificación, servicio, rotación, notificaciones ntfy, integridad, informe completo, tareas y ayuda detallada) y modo directo `-Opcion N` para automatización.
- **Verificado en caliente**: `snort -T` con 55 reglas, disparo real de `1000090`, `1000101`, `1000105` y `1000110`, gestor probado y `verify_snort.ps1` 28/28.

## 🔎 Novedades de la 2.2.3 — Snort 2.9.x Win64 IDS nativo

- **Despliegue automatizado (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: configura Snort 2.9.x Win64 en modo pasivo sobre el adaptador LAN físico vía **Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), coexistiendo con `WinDivert` (GoodbyeDPI) sin interferir en el puerto `53`.
- **27 reglas locales (`SID 1000001`–`1000081`)**: detectan dominios monitorizados, pings ICMP en LAN, escaneos Nmap (SYN/FIN/XMAS/NULL/Payload), intentos SSH (`:22`) y RDP (`:3389`), fugas DNS/DoT fuera de AdGuard/Tor, tráfico mDNS/LLMNR/NBT-NS y ataques WPAD.
- **Servicio persistente, push DPAPI/Tor y rotación (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: servicio NSSM `SnortIDS`, vigilancia automática en el Watchdog, rotación de `alert.ids` y avisos `ntfy` cifrados con DPAPI vía Tor SOCKS5 (`127.0.0.1:9050`) con *rate-limit* y sanitización de IPs internas.
- **Comprobación en 1 clic y reversión limpia**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) y `revert_snort.ps1`. Guía completa en [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.md).

```powershell
# Simular e instalar Snort IDS integrado con The Fortress (Administrador)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Comprobar Snort + The Fortress o revertir solo Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ Novedades de la 2.2.0 — Blindaje criptográfico y cadena de suministro

- **Puente DoH/Tor sin huella + *EDNS0 Padding* (`scripts/doh-tor-bridge.js`)**: elimina el `User-Agent` único, rellena paquetes DNS en bloques de 128 bytes (RFC 8467) y rota circuitos SOCKS5 cada 10 minutos con `IsolateSOCKSAuth`.
- **ControlPort `9051` autenticado (`CookieAuthentication 1`)**: bloquea consultas no privilegiadas locales hacia Tor mientras `watchdog.ps1` y `tor-bridges.ps1` autentican automáticamente por cookie/contraseña.
- **Anti-bypass DoQ (`853/UDP`) e IPs DoH públicas (`443`)**: reglas coordinadas en Windows Firewall y `nftables` (y desactivables temporalmente por `failsafe-dns.ps1` en emergencia).
- **Secretos `.env` cifrados con Windows DPAPI (`scripts/protect-env-secrets.ps1`)** y consultas de `ai_dns_guard.js` a Gemini enrutadas por Tor SOCKS5 (`AI_USE_TOR=1`, *fail-closed*).
- **Integridad Authenticode + CI/Release blindado**: validación de firma en binarios críticos, Actions fijadas por SHA inmutable, **CodeQL** JS y firma **SLSA Provenance** en releases.

```powershell
# Ver estado o cifrar secretos de config\.env con Windows DPAPI (como Administrador)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ Novedades de la 2.1.0 — Endurecimiento de red y Tor

- **Puentes Tor asistidos (`scripts/tor-bridges.ps1`)**: detecta bloqueo de Tor
  vía `ControlPort 9051` (migración idempotente con `-EnsureControl`) o fallos
  persistentes de salida, y aplica `snowflake` u `obfs4` tras validar con
  `tor.exe --verify-config` y copia `.bak-bridges-*`. Reversible con `-Undo`.
- **Rotación verificada de upstreams (`scripts/rotate-upstream.ps1`)**: prueba
  resolución y DNSSEC (bit `AD`) de `127.0.0.1:5336`, `127.0.0.1:5350` y
  `127.0.0.1:5335` antes de cambiar; exige `UPSTREAM_ROTATION=1` en
  `config/.env` (tarea diaria `AdGuardHome_Fortress_UpstreamRotate` a las 04:00),
  valida invariantes YAML + `--check-config` y revierte automáticamente si falla
  la comprobación posterior por el puerto 53.
- **Alertas externas opt-in (`scripts/fortress-alerts.ps1`)**: avisa por `ntfy`
  (`https://` o `http://127.0.0.1`/`localhost`) o Telegram (TLS 1.2+) cuando el
  pipeline cae o el failsafe entra en emergencia. Solo envía equipo, nivel,
  código, mensaje fijo y hora UTC (nunca dominios ni consultas), con límite de
  frecuencia `ALERT_MIN_INTERVAL`.
- **Anti-fuga Linux con `nftables` (`scripts/linux/nftables-fortress.sh`)**:
  tabla aislada `inet fortress` con UID numérico de Tor (`--tor-uid N`),
  `--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` y `--status`.

Claves opt-in añadidas a `config/.env` (migradas automáticamente por el
instalador sin sobrescribir valores existentes): `UPSTREAM_ROTATION`,
`UPSTREAM_CANDIDATES`, `ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`,
`TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` y `ALERT_MIN_INTERVAL`.

```powershell
# Diagnóstico de puentes Tor y validación del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Verificación / simulación de rotación de upstreams (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Estado de alertas externas opt-in
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ Riesgos Conocidos y Limitaciones Operativas

Antes de desplegar la fortaleza en entornos de producción o estaciones de juego diario, ten en cuenta los siguientes aspectos técnicos:

1. **Impacto de GoodbyeDPI / WinDivert en Anticheats y EDRs**:
   - GoodbyeDPI utiliza el driver de filtrado de paquetes a nivel de kernel [WinDivert](https://reqrypt.org/windivert.html).
   - Algunos sistemas antitrampas de videojuegos modernos (e.g. *Vanguard*, *Easy Anti-Cheat*, *BattlEye*) o soluciones EDR corporativas pueden detectar la presencia o inyección de paquetes de WinDivert como actividad anómala o conflicto de hooks. Si experimentas incompatibilidades, puedes pausar o desinstalar el servicio GoodbyeDPI sin afectar a la resolución DNS local por Tor.
2. **Latencia Inicial de Resolución DNS por Tor**:
   - Las consultas DNS que pasan a través de los tres saltos de la red Tor experimentan una latencia típica de entre **200 ms y 800 ms** en la primera consulta (miss de caché).
   - No obstante, gracias a la **Caché Optimista en RAM** (32 MB / 100.000+ registros), las consultas posteriores a dominios frecuentes se resuelven de forma instantánea en **0 ms**, refrescando en segundo plano sin penalizar la experiencia de navegación del usuario.
3. **Bloqueo Preventivo de TLDs de Alto Riesgo (`.zip`, `.mov`, etc.)**:
   - La configuración por defecto bloquea dominios que emplean TLDs frecuentemente asociados con campañas de phishing y suplantación de extensiones de archivos (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream`, etc.). Si necesitas acceder a algún sitio corporativo legítimo bajo estos TLDs, puedes añadir una regla de excepción en `Filtros -> Reglas personalizadas` en el panel web de AdGuard Home (ej: `@@||ejemplo.zip^`).
4. **Redes universitarias, corporativas, portales cautivos y VPNs**:
   - En campus o empresas, el failsafe ve el puerto local `127.0.0.1:53` vivo y mantiene bloqueado el puerto `53` externo mientras una VPN *Split-DNS* o un *Kill-Switch* choca con el firewall WFP y con `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Consulta el diagnóstico detallado y cómo convivir o pausar de forma limpia en [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md#uso-en-universidades-centros-de-trabajo-y-con-vpn).

---

## 📁 Estructura del Repositorio

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Configuración maestra blindada de AdGuard Home
│   ├── torrc.template                # Configuración endurecida del servicio Tor
│   ├── unbound.conf.template         # Resolutor recursivo: solo loopback + DNSSEC
│   ├── snort.conf.template           # Plantilla pasiva Snort 2.9.x Win64 (checksum_mode: none)
│   ├── local.rules                   # 55 reglas locales IDS (fuerza bruta, escaneos, fugas DNS, WPAD, descargas)
│   └── .env.example                 # Variables de entorno y credenciales de ejemplo
├── scripts/
│   ├── install_fortress.ps1         # Instalador automatizado para Windows 11/10
│   ├── test_fortress.ps1            # Suite de comprobación de salud y diagnósticos
│   ├── watchdog.ps1                 # Watchdog de supervisión y autorrecuperación (incluye SnortIDS)
│   ├── setup-snort.ps1              # Integración pasiva de Snort 2.9.x Win64 + Npcap + NSSM
│   ├── snort-notify.ps1             # Watcher push ntfy cifrado con DPAPI vía Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotación y archivado de C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Analizador en tiempo real, estado y reparaciones
│   ├── windows-edition.ps1          # Detección de Home/Pro/Education/Enterprise
│   ├── apply-edition-hardening.ps1  # Hardening reversible según la edición
│   ├── ai_dns_guard.js              # Centinela AI de detección de amenazas y DGA
│   ├── decoy_dns.js                 # Generador de tráfico señuelo y ofuscación
│   ├── setup-unbound.ps1            # Instala el resolutor recursivo (hash verificado)
│   ├── apply-dns-profile.ps1        # Perfiles tor / speed / censorship / privacy
│   ├── rotate-upstream.ps1          # Rotación verificada de upstreams con DNSSEC y rollback
│   ├── tor-bridges.ps1              # Puentes obfs4/snowflake con --verify-config y ControlPort
│   ├── fortress-alerts.ps1          # Alertas externas opt-in por ntfy/Telegram (sin consultas)
│   ├── doh-tor-bridge.js            # Puente DNS-over-HTTPS sobre SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, servicios, watchdog, firewall, integridad
│   ├── watchdog-guard.ps1           # Resucita el watchdog y repara reglas/servicios
│   ├── integrity-check.ps1          # Manifiesto SHA256 y restauración
│   ├── harden-browser-privacy.ps1   # Fingerprint uniforme y cookies aisladas
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 desactivados
│   └── linux/nftables-fortress.sh   # Reglas anti-fuga nftables para Linux (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Lanzador silencioso en segundo plano para Watchdog
│   ├── start_ai_guard.vbs           # Lanzador silencioso para Centinela AI
│   └── start_decoy.vbs              # Lanzador silencioso para Tráfico Señuelo
├── docs/
│   ├── ARCHITECTURE.md              # Documentación técnica y modelo de amenazas
│   ├── EDICIONES-WINDOWS.md         # Matriz por edición y funcionamiento por Ethernet
│   └── WINDOWS_PORT_53_FIX.md       # Explicación a fondo del fix para SharedAccess
├── tools/                           # Scripts utilitarios para migración y hardening avanzado
│   ├── build_master_fortress.js     # Constructor de configuración unificada
│   ├── apply_full_frontier_hardening.js # Optimizador TLS local y amnesic logs
│   ├── apply_maximum_hardening.js   # Inyector de protección Bogus NXDOMAIN y TTL
│   ├── apply_server_security_privacy.js # Restricciones de red privada y rate limiting
│   └── update_adguard_settings.js   # Actualizador selectivo de reglas y bootstraps
├── COMPROBAR_SNORT.cmd              # Comprobación en 1 clic de Snort IDS + The Fortress
├── GESTOR_SNORT.cmd                 # Menú de gestión de Snort IDS (12 opciones)
├── snort-manager.ps1                # Programa de gestión de Snort IDS (estado, alertas, reglas, servicio...)
├── verify_snort.ps1                 # Suite de verificación integral de Snort IDS
├── revert_snort.ps1                 # Reversión limpia de Snort sin tocar AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Guía técnica completa de Snort 2.9.x en Windows 11
├── CHANGELOG.md                     # Registro detallado de versiones y correcciones
├── CONTRIBUTING.md                  # Guía de contribución y estándares del código
├── SECURITY.md                      # Política de seguridad y reporte de vulnerabilidades
├── .gitignore                       # Protección estricta de credenciales, logs y claves
├── LICENSE                          # Licencia MIT
└── package.json                     # Metadatos del proyecto
```

---

## 📚 Wiki Oficial y Documentación Completa

Toda la documentación técnica exhaustiva está disponible en la **[Wiki Oficial de GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

* 📖 **[Manual Maestro Integral de la Fortaleza (wiki-adguard)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard)**: Filosofía, modelo de amenazas, diagramas y configuración completa.
* 🏛️ **[Arquitectura y Flujo de Datos](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos)**: Diagrama de secuencia temporal, caché optimista en RAM y ciclo de paquetes.
* 🔒 **[Criptografía DNSSEC & Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica)**: Cadena de confianza (KSK/ZSK/RRSIG) y neutralización del secuestro por ISPs.
* 🛠️ **[Solución Definitiva al Puerto 53 en Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11)**: Ingeniería inversa de `ipnathlp.dll`, uso de `IcsDnsEnabled` y arbitraje de sockets.
* 🤖 **[Centinela AI y Tráfico Señuelo](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo)**: Algoritmo de Entropía de Shannon para DGA, balizas C2 y jitter aleatorio (20-55s).
* 🎯 **[Listas Negras y Feeds de Amenazas](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia)**: Directorio de listas activas, sintaxis avanzada y feeds dinámicos (URLhaus/ThreatFox).
* 🌐 **[Hardening de Navegadores y Sistemas](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas)**: Encrypted Client Hello (ECH), desactivación de LLMNR, NetBIOS y WPAD en Windows.
* 🔎 **[Snort 2.9.x IDS Nativo en Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11)**: Integración pasiva con Npcap y WinDivert, 55 reglas locales, gestor de consola, alertas `ntfy` vía Tor y reversión.
* 📡 **[Integración en Router y Dispositivos Móviles](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles)**: Protección para toda la LAN (Smart TVs, móviles, consolas) y VPN móvil (WireGuard/Tailscale).
* ⚡ **[Benchmarks y Pruebas de Rendimiento](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento)**: Latencia en 0 ms con caché optimista, impacto de memoria (< 180 MB) y scripts de prueba.
* 🚨 **[Runbook de Operaciones y Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery)**: Procedimientos de mantenimiento, rotación de Tor y playbooks ante incidentes.
* 🏫 **[Redes Universitarias, VPN y Cortes de Conexión](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red)**: Diagnóstico completo en campus (*eduroam*), portales cautivos, choque VPN + DNS y otros cortes de red.
* 🔍 **[Comprobación Cero Confianza (Cero Fe)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias)**: 8 pruebas independientes y destructivas para demostrar que toda la protección actúa de verdad.

---

## 💚 Apoyar el proyecto (Revolut)

El proyecto es y seguirá siendo open source bajo licencia MIT. Si te resulta
útil, puedes donar directamente a mi cuenta de Revolut, sin tiendas, licencias
ni pedidos de por medio:

**https://revolut.me/jpscalero**

El botón **Sponsor** de GitHub usa el enlace declarado en
[`.github/FUNDING.yml`](.github/FUNDING.yml). No hay pasarela propia, ni carrito,
ni datos de clientes: la donación se hace en Revolut y este repositorio no
recibe nada.

## 🧭 Canales oficiales (todo en GitHub)

| Qué | Dónde |
|---|---|
| Código y documentación | Este repositorio y [`docs/`](docs/) |
| Descargas | [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Soporte comunitario | [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Donaciones | [Revolut](https://revolut.me/jpscalero) |

No hay página web externa: la portada, la documentación técnica y las novedades
viven en el README, en `docs/` y en las releases de GitHub.

## 👤 Autor
* **jpscalero** - [GitHub](https://github.com/jpscalero)

## 📄 Licencia y Políticas
* **Licencia**: Licencia MIT. Consulta el archivo [LICENSE](LICENSE) para más detalles.
* **Historial de Cambios**: Consulta [CHANGELOG.md](CHANGELOG.md).
* **Seguridad y Reportes**: Consulta [SECURITY.md](SECURITY.md).
* **Guía de Contribución**: Consulta [CONTRIBUTING.md](CONTRIBUTING.md).

---

## 🧭 Estado del proyecto y fases

| Fase | Contenido | Estado |
|---|---|---|
| 1. Profesionalización | CI real (PowerShell, Node, config, secretos, docs), plantillas de issues y PR, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Correcciones de producción | Failsafe de red, ACL de `config/.env`, Node portable con SHA256, lanzadores `.cmd`/`.vbs` y watchdog sin bucles | ✅ |
| 3. Privacidad y endurecimiento | `AI_MODE`, aislamiento de circuitos Tor, firewall 853/mDNS, DoH del navegador, suite de 27 pruebas | ✅ |
| 4. Operación | Desinstalador con rollback, tests sin red, `-DryRun` en el instalador, perfil Docker/Linux + `nftables` | ✅ |
| 5. Independencia y protección | Unbound recursivo, perfiles DNS, rotación verificada, puentes Tor, alertas opt-in, capa anti-manipulación e integridad SHA256 | ✅ |

## 🔒 Privacidad del centinela: AI_MODE

El centinela necesita ver dominios para detectar DGA y beaconing, y eso choca con
la promesa de privacidad. `AI_MODE` hace el compromiso explícito:

| Modo | Qué sale del equipo | Detección | Uso recomendado |
|---|---|---|---|
| `off` | Nada | Heurística local | Máxima privacidad |
| `local` | Nada (modelo en `127.0.0.1:11434`) | Modelo local | Con GPU/RAM suficiente |
| `aggregate` *(por defecto)* | Hash con sal + entropía, longitud y TLD | Media | Uso diario |
| `full` | Dominio completo a Gemini | Alta | Depuración |

## 🧪 Verificación

```powershell
# Suite completa (requiere administrador)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Tests unitarios del centinela (sin red, sin admin, sin credenciales)
node --test tests/

# Invariantes de configuración (YAML + garantías de privacidad)
python tools/validate_fortress_config.py
```

> **Verificación 2026-11-28:** se corrigieron el heartbeat/ACL del watchdog, el
> acceso al manifiesto, el NetBIOS pendiente y la robustez de las pruebas DNS.
> Resultado final: **23/23**. Informe completo, causas raíz y límites de DNS en
> [docs/VERIFICACION-2026-11-28.md](docs/VERIFICACION-2026-11-28.md).
>
> Con las reglas anti-fuga actuales, el DNS automático (DHCP) no resuelve; el
> estado funcional es `127.0.0.1` y el failsafe lo mantiene. No desactivar el
> failsafe ni abrir el puerto 53 sin revisar el modelo de amenazas.

## 🆘 Si algo falla

1. **Sin Internet tras un cambio**: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Sin resolución en general**: revisa `failsafe.log`; el modo emergencia deja DNS público.
3. **Volver atrás del todo**: `scripts\uninstall_fortress.ps1` (conserva datos salvo `-RemoveData`).
4. Guía completa en [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

## 📚 Documentación

| Documento | Contenido |
|---|---|
| [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.md) | Instalación desde cero para principiantes |
| [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.md) | Home/Pro/Education/Enterprise, módulos y Ethernet |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Diseño y flujo de datos |
| [docs/LIMITS.md](docs/LIMITS.md) | Qué NO protege la fortaleza |
| [docs/THREAT-MODEL.md](docs/THREAT-MODEL.md) | Modelo de amenazas |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) | Fallos típicos y solución |
| [docs/ANALYZER.md](docs/ANALYZER.md) | Analizador en tiempo real y reparaciones |
| [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.md) | Roadmap completo de la arquitectura (`2.2.1 → 5.0.0`) con criterios de salida |
| [docs/LINUX.md](docs/LINUX.md) | Perfil Linux/Docker |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.md) | Integración nativa de Snort 2.9.x Win64 IDS, reglas locales, alertas Tor/`ntfy`, comprobación en 1 clic y reversión |
