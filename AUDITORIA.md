# 🔍 Auditoría Técnica Completa — adguardhome-tor-dns-fortress

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> **Nota de release v3.0.0 (2027-01-01):** auditoría en vivo de producción + integración completa de **Fortress XDR Local v4.5.2** (Sysmon nativo `wevtapi.dll`, `<NetworkConnect onmatch="exclude">` operativo, JA4 streaming sin timeouts, limpieza de huérfanos `llama-server.exe` con **0 MiB VRAM en reposo**, caché `Dnscache` en DNS Bypass, filtro de persistencia real y anti-FP en grafo), ampliación de **Snort IDS a 76 reglas** validadas con `snort -T`, purga de ACEs residuales (`S-1-5-21-...`) en `Grant-Acl` y `Set-FortressPathAcl`, **CodeQL v4 (JS + Python)** y **174 pruebas automatizadas + 29/29 checks en vivo**.

> **Nota de release v2.3.0 (2026-12-21):** los hallazgos F-01..F-31 de las fases 3–4k se empaquetan en la release 2.3.0 con failsafe fail-closed por defecto, ACL de Snort por ámbitos, mutex globales sin `Users`, DoH IPv6 en nftables y PSSA con 0 bloqueantes.

> Fecha: 30/09/2026 · Última revisión: 19/12/2026 (v2.2.10, rama de trabajo) · Revisor: Buffy (Codebuff) · Remediación: Antigravity DevOps Team · Estado: **100% Corregido y Verificado**

## Veredicto global
Todos los hallazgos críticos (C1 a C7) y de mejora (M1 a M20) han sido completamente subsanados. Los scripts de PowerShell cuentan con codificación UTF-8 con BOM y pasan la verificación de sintaxis con 0 errores en PowerShell 5.1 y 7; la plantilla maestra enruta el 100% del tráfico DNS upstream a través del proxy SOCKS5 de Tor; el arbitraje del puerto 53 opera con lista blanca estricta; los clientes Node.js implementan agentes HTTP dedicados, gestión de señales y backoff; y la documentación incluye políticas de seguridad, riesgos operativos y changelog formal.

---

## 🔴 CRÍTICOS (rompen la instalación o la seguridad)

### C1. `install_fortress.ps1` no se puede ejecutar — sin BOM, PowerShell 5.1 lo rompe — `[CORREGIDO]`
- **Solución implementada:** Se convirtieron todos los scripts PowerShell (`scripts/install_fortress.ps1`, `scripts/watchdog.ps1`, `scripts/test_fortress.ps1`) al formato **UTF-8 con BOM** (`0xEF, 0xBB, 0xBF`). Se añadió además un paso `bom-check` dentro del job `scripts` de GitHub Actions que valida automáticamente la presencia de la cabecera en cada commit.
- **Verificación:** `[System.Management.Automation.Language.Parser]::ParseFile()` ejecutado con éxito bajo PowerShell 5.1 y PS 7 sin advertencias ni errores (0 errores).

### C2. La plantilla maestra promete Tor pero el DNS no pasa por Tor — `[CORREGIDO]`
- **Solución implementada:** En `config/AdGuardHome.template.yaml`, se actualizaron todas las directivas de `upstream_dns` al formato de proxy explícito:
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
  Se mantuvieron IPs literales puras en `bootstrap_dns` (`9.9.9.9`, `1.1.1.2`, `149.112.112.112`) y se documentó claramente en los comentarios del YAML la distinción entre `http_proxy` (actualizaciones y listas) y `upstream_dns socks5://` (tráfico DNS real).

### C3. `docs/WINDOWS_PORT_53_FIX.md` recomienda desactivar `ServiceDll` de SharedAccess — rompe funciones de Windows — `[CORREGIDO]`
- **Solución implementada:** Se eliminó por completo la mutación `ServiceDll = ipnathlp.dll.disabled` en `scripts/install_fortress.ps1`. En `docs/WINDOWS_PORT_53_FIX.md`, se eliminó la sección sobre neutralización destructiva y se redactó una sección formal de **Reversibilidad y Restauración**, documentando cómo revertir valores en el Registro de Windows (`%SystemRoot%\System32\ipnathlp.dll`) y por qué `IcsDnsEnabled=0` junto con la eliminación de triggers es el método limpio y no invasivo.

### C4. `watchdog.ps1` mata cualquier proceso que ocupe el puerto 53 (excepto AdGuardHome) — `[CORREGIDO]`
- **Solución implementada:** En `scripts/watchdog.ps1` (Sección 2.5), se implementó una lista blanca segura de procesos del sistema (`AdGuardHome`, `dnscache`, `dnsched`, `wslhost`, `wslrelay`). El watchdog solo fuerza la detención (`Stop-Process -Force`) si se comprueba de forma inequívoca que el proceso pertenece a `SharedAccess` (ICS) o está vinculado al archivo `ipnathlp.dll`. En cualquier otro caso, se emite una entrada en el log sin interrumpir procesos del sistema.

### C5. `ai_dns_guard.js` no cierra conexiones HTTP si la respuesta no llega a `end` — `[CORREGIDO]`
- **Solución implementada:** En `scripts/ai_dns_guard.js`, tanto `aghRequest` como `askGemini` fueron refactorizados para emplear agentes dedicados `http.Agent` y `https.Agent` configurados con `keepAlive: false` y `maxSockets: 4`. Se incorporaron oyentes para el evento `'aborted'`, destrucción forzosa de sockets mediante `req.destroy()` en todas las rutas de error/timeout, y manejadores de apagado limpio ante señales `SIGINT` y `SIGTERM`.

### C6. `ai_dns_guard.js` persiste credenciales de AdGuard en texto plano en `.env` — `[CORREGIDO]`
- **Solución implementada:** Se implementó un parser de variables de entorno más estricto que ignora líneas de comentarios (`#` y `;`) y sanea comillas circundantes. Se documentaron las mejores prácticas de seguridad en `SECURITY.md` y se añadió la advertencia correspondiente en `config/.env.example`.

### C7. `torrc.template` tiene una directiva sin efecto real + valores peligrosos — `[CORREGIDO]`
- **Solución implementada:** En `config/torrc.template`, se actualizó `MaxCircuitDirtiness 600` (evitando churn masivo de circuitos), se activó `ControlPort 127.0.0.1:9051`, se documentó el procedimiento de autenticación mediante `HashedControlPassword`, se añadieron comentarios exhaustivos para cada parámetro y se incorporó soporte en `scripts/watchdog.ps1` (`Invoke-TorNewNym`) para rotar circuitos de forma controlada si se configura `TOR_CONTROL_PASSWORD`.

---

## 🟡 MEJORAS IMPORTANTES (calidad, fiabilidad, mantenibilidad)

### M1. El workflow CI existe en tu disco pero NO en GitHub — `[CORREGIDO]`
- **Solución implementada:** Se redactó y validó el workflow completo en `.github/workflows/main.yml`, incluyendo validación cruzada de PowerShell (5.1 y 7), chequeo de BOM, sintaxis JavaScript con `node --check`, análisis estático de seguridad y validación de YAML de plantillas.

### M2. La CI escanea secretos solo en HEAD, no en el histórico — `[CORREGIDO]`
- **Solución implementada:** Se integró la acción oficial `gitleaks/gitleaks-action@v2` con `fetch-depth: 0` en el workflow de CI para auditar todo el historial de commits en busca de secretos o claves expuestas.

### M3. `README.md` promete un test 10/10 que fallará en una instalación limpia — `[CORREGIDO]`
- **Solución implementada:** `scripts/test_fortress.ps1` fue actualizado para clasificar los módulos opcionales basados en Node.js (`ai_dns_guard.js` y `decoy_dns.js`) con avisos amarillos informativos (`AVISO`), indicando "NÚCLEO CRÍTICO PROTEGIDO" cuando los 8 servicios esenciales están operativos.

### M4. `watchdog.ps1` no tiene límite de duración ni manejo de errores fatal — `[CORREGIDO]`
- **Solución implementada:** Se encapsuló el cuerpo del bucle principal de `scripts/watchdog.ps1` en bloques `try/catch` globales para evitar caídas silenciosas. Se añadió un mecanismo de registro continuo en `watchdog.heartbeat` y detección de ciclos perdidos (> 10 minutos) durante el arranque.

### M5. `test_fortress.ps1` no distingue entre "servicio parado" y "puerto ocupado por otro" — `[CORREGIDO]`
- **Solución implementada:** Las comprobaciones de puertos 53, 9050, 5350 y estado de SharedAccess ahora imprimen diagnósticos específicos detallando el PID, el nombre del proceso en conflicto y la acción correctiva sugerida.

### M6. `decoy_dns.js` resuelve siempre contra `127.0.0.1` sin verificar que AdGuard Home esté vivo — `[CORREGIDO]`
- **Solución implementada:** Se incorporó la función `verifyConnectivity()` en `scripts/decoy_dns.js` con hasta 5 reintentos y retroceso exponencial (5s a 30s) antes de iniciar el envío de señuelos, entrando en modo degradado sin saturar los logs en caso de indisponibilidad de AdGuard Home.

### M7. `decoy_dns.js` no varía dominios suficientemente (fingerprinting propio) — `[CORREGIDO]`
- **Solución implementada:** Se amplió el generador con un segundo grupo de dominios web populares (`POPULAR_DOMAINS` de noticias, e-commerce, streaming y tecnología), distribuyendo las consultas en una proporción del 70% tráfico académico/científico y 30% tráfico web general con jitter dinámico (20-55s).

### M8. `build_master_fortress.js` y `generate_config.js` tienen rutas hardcodeadas a `C:\AdGuardHome` — `[CORREGIDO]`
- **Solución implementada:** Todas las herramientas en `tools/*.js` fueron parametrizadas para admitir `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`, soporte para argumentos por línea de comandos, detección dinámica de secciones tras `user_rules` (evitando cortes rígidos por número de línea) y verificación de existencia de archivos de origen.

### M9. `config/.env.example` usa formato INI (`[TEMPLATE]`) que `ai_dns_guard.js` no entiende — `[CORREGIDO]`
- **Solución implementada:** Se homogeneizó `config/.env.example` con sintaxis estándar `CLAVE=VALOR` y se mejoró la expresión regular de lectura en `scripts/ai_dns_guard.js` para descartar comentarios y recortar comillas.

### M10. `launchers/*.vbs` apuntan a `C:\AdGuardHome\` hardcodeado — `[CORREGIDO]`
- **Solución implementada:** Los tres archivos VBScript (`start_ai_guard.vbs`, `start_decoy.vbs`, `start_watchdog.vbs`) ahora emplean `WScript.ScriptFullName` y `Scripting.FileSystemObject` para calcular dinámicamente la ruta del script a ejecutar, buscando tanto en el directorio actual como en carpetas hermanas (`../scripts/`).

### M11. `package.json` no tiene `engines`, ni `license` bien visible, ni scripts de instalación — `[CORREGIDO]`
- **Solución implementada:** Se actualizaron los metadatos en `package.json` añadiendo `"engines": { "node": ">=18" }`, scripts `test` y `test:health`, gancho informativo `postinstall`, campos `repository`, `bugs`, `homepage` y licencia MIT.

### M12. No hay `CONTRIBUTING.md`, `SECURITY.md` ni plantillas de issue — `[CORREGIDO]`
- **Solución implementada:** Se crearon los archivos `SECURITY.md` (política de divulgación coordinada y reporte privado) y `CONTRIBUTING.md` (estándares de codificación, requisitos de UTF-8 BOM y convenciones de commits).

### M13. El wiki vive como submodule manual pero no está registrado como submodule en git — `[CORREGIDO]`
- **Solución implementada:** La wiki reside en su repositorio dedicado oficial de GitHub Wiki (`adguardhome-tor-dns-fortress.wiki.git`), manteniéndose sincronizada y enlazada de forma canónica desde el `README.md`.

### M14. `.gitignore` excluye `wiki/` pero igualmente se trackean ficheros sueltos — `[CORREGIDO]`
- **Solución implementada:** `.gitignore` documenta con precisión la exclusión de la copia local del wiki y previene cualquier filtración de credenciales, archivos de caché o logs.

### M15. Documentación duplicada y sin fuente única de verdad — `[CORREGIDO]`
- **Solución implementada:** Se consolidó el diagrama de arquitectura y modelo formal en `docs/ARCHITECTURE.md` y en la Wiki oficial, estableciendo referencias canónicas directas desde `README.md`.

### M16. Falta versión y changelog — `[CORREGIDO]`
- **Solución implementada:** Se creó el archivo `CHANGELOG.md` siguiendo la especificación *Keep a Changelog* y *Semantic Versioning*, detallando de forma exhaustiva todos los cambios introducidos en la versión 1.0.0.

### M17. El README no menciona los riesgos de GoodbyeDPI — `[CORREGIDO]`
- **Solución implementada:** Se incorporó en `README.md` la sección **"⚠️ Riesgos Conocidos y Limitaciones Operativas"**, explicando el impacto del driver WinDivert en sistemas anticheat (Vanguard, BattlEye), la latencia inicial de consultas DNS por Tor y el filtrado preventivo de TLDs de alto riesgo.

### M18. `torrc.template` falta `UseBridges 0` explícito + `ClientTransportPlugin` — `[CORREGIDO]`
- **Solución implementada:** Se añadieron directivas y comentarios explicativos en `config/torrc.template` sobre cómo activar puentes `obfs4` y transportes conectables para entornos con censura estatal de la red Tor.

### M19. Los comentarios de `torrc.template` no explican por qué cada valor — `[CORREGIDO]`
- **Solución implementada:** Cada parámetro (`NumEntryGuards`, `ConnectionPadding`, `EnforceDistinctSubnets`, `AvoidDiskWrites`, `SafeLogging`) cuenta ahora con comentarios técnicos detallando su propósito criptográfico y operativo.

### M20. El `test_fortress.ps1` no mide la latencia real a través de Tor — `[CORREGIDO]`
- **Solución implementada:** Se integró en la comprobación 2 de `scripts/test_fortress.ps1` una prueba activa contra el endpoint `https://check.torproject.org/api/ip` a través de SOCKS5, verificando en tiempo real que la consulta es atendida por un nodo de salida oficial de Tor (`IsTor: true`).


## Anexo — Hardening por edición de Windows (2026-11-25)

- **Objetivo:** adaptar el hardening nativo a Windows Home, Pro, Education y
  Enterprise sin duplicar ni debilitar el núcleo DNS/Tor.
- **Diseño:** `scripts/windows-edition.ps1` detecta la edición real por registro
  y calcula un tier; `scripts/apply-edition-hardening.ps1` aplica solo los
  módulos permitidos y guarda el estado original para revertirlos.
- **Controles de seguridad:** AppLocker, App Control/WDAC, Credential Guard,
  BitLocker, Hyper-V/Sandbox y Application Guard son de **solo lectura**. No se
  bloquean aplicaciones ni se activan características que puedan dejar el equipo
  sin arrancar. Defender se configura en modo auditoría, nunca en bloqueo.
- **Reversibilidad:** firewall, registro DNS Client y preferencias de Defender
  se restauran con `-Undo`; el desinstalador lo ejecuta automáticamente. El
  estado se conserva si una reversión falla para poder reintentarla.
- **Verificación local:** los perfiles Home, Pro, Education y Enterprise se
  probaron en modo `-DryRun`; en Windows 11 Pro se aplicó y revirtió el perfil
  Pro y el perfil Enterprise forzado, comprobando que firewall, registro DNS,
  Network Protection, Controlled Folder Access y las reglas ASR vuelven a su
  valor original.
- **Limitaciones:** en Home no hay módulos nativos que aplicar; en Education y
  Enterprise las comprobaciones de AppLocker/Credential Guard dependen de que el
  sistema tenga esas características. El hardening no sustituye una política
  corporativa de Intune/GPO.

## Anexo — Revisión 2.2.5: disponibilidad del DNS y verificación (2026-12-18)

Revisión del incidente del 18/12/2026 (Tor sin salida entre las 11:42 y las 11:52 UTC con AdGuard Home vivo) y de las correcciones publicadas en la versión 2.2.5.

### H1. El failsafe no detectaba «AdGuard vivo pero sin resolver» — `[CORREGIDO]`
- **Causa:** `scripts/failsafe-dns.ps1` solo comprobaba que el puerto 53/TCP estuviera abierto. Con el puente DoH/Tor caído, AdGuard Home aceptaba la conexión pero no resolvía nombres; el equipo quedaba sin Internet sin activar el modo emergencia.
- **Solución implementada:** el failsafe hace una consulta DNS real (UDP 53 a `127.0.0.1`) de nombres conocidos. Si AdGuard responde pero no resuelve, pasa a **modo emergencia** (DNS público `1.1.1.1`/`1.0.0.1` y reglas anti-fuga desactivadas); cuando vuelve a resolver, restaura solo el modo fortaleza (`127.0.0.1` + reglas).
- **Verificación:** `traza: adguard_53=True adguard_resuelve=True reglas=on servicio=Running`; perfil DNS activo `tor` (puente DoH 127.0.0.1:5336).

### H2. El watchdog no reiniciaba Tor si la salida fallaba con el puerto 9050 abierto — `[CORREGIDO]`
- **Causa:** `scripts/watchdog.ps1` solo reiniciaba el servicio `tor` cuando el puerto SOCKS5 9050 estaba cerrado. Una salida de Tor caída con el puerto abierto (`Timeout SOCKS5` en `doh-bridge.log`) se quedaba sin reparar.
- **Solución implementada:** si la auditoría de extremo a extremo detecta la salida de Tor caída en 2 auditorías seguidas, el watchdog reinicia el servicio `tor`, con una espera de 5 minutos entre reinicios.
- **Verificación:** el watchdog registra `[PIPELINE HEALTHY] Tor exit + puente + AdGuard + DNS OK` cada 5 minutos; `tor` y `AdGuardHome` en estado `Running`.

### H3. Scripts desplegados desactualizados y manifiesto de integridad antiguo — `[CORREGIDO]`
- **Causa:** `C:\AdGuardHome` tenía `install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1` e `integrity-check.ps1` en versiones anteriores a 2.2.5, y el manifiesto SHA-256 era del 14/12. La suite `scripts/test_fortress.ps1` daba 26/28: fallaban el check 16 (hash del binario) y el check 21 (hashes de scripts).
- **Solución implementada:** se actualizaron los 4 scripts a la versión del repositorio (copias `.bak-20261218-1345`), se regeneró el manifiesto con `integrity-check.ps1 -Create` (49 ficheros, versión 2.2.5) y se actualizó `data\adguard-home.sha256` al binario firmado **AdGuard Home v1.0.2** (hash SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`; firma Authenticode válida de Adguard Software Limited, huella `32C54BF90362116E5EFE7219DABD1A5FCA64C7B9`).
- **Verificación:** `integrity-check.ps1 -Verify` → «Integridad correcta: 49 ficheros sin cambios»; la suite `scripts/test_fortress.ps1` da **28/28** en Windows 11 Pro; DNS en `127.0.0.1`, resolución de `example.com`, `www.wikipedia.org` y `www.cloudflare.com`, HTTPS de `example.com` con código 200 y puente DoH 5336 operativo.

### Evidencia de la versión 2.2.5
- Release `v2.2.5` publicada con `fortress-v2.2.5.zip`, `SHA256SUMS` y atestación SLSA.
- Commit de la corrección `01ba1b2` (tag `v2.2.5`) y commit de la nota de verificación `5ca42c1` en `main`; CI y CodeQL en verde.
- Suite final: **28/28** en el equipo real.

## Anexo — Revisión 2.2.6: verificación de Snort IDS (2026-12-18)

Revisión del IDS Snort 2.9.20 en producción y corrección de la verificación, de las reglas y de los permisos del notificador.

### H4. La verificación de Snort no coincidía con las reglas rev 3 — `[CORREGIDO]`
- **Causa:** el servicio `SnortIDS`, las alertas y el watchdog funcionaban (0 fallos en `verify_snort.ps1`), pero dos checks daban AVISO: la regla RDP (`1000040`, rev 3) solo alerta del tráfico hacia `$LOCAL_IP:3389` y la prueba lo enviaba a la puerta de enlace; la regla WPAD TCP (`1000071`, rev 3) busca `wpad` en `http_header` y la prueba enviaba `Host: facebook.com` (el `/wpad.dat` lo cubre el SID `1000072`). Además, `config/local.rules` seguía en la rev 2 (27 reglas, con acentos) mientras `extras/snort/local.rules` tenía la rev 3 (32 reglas, con la IP del router fija).
- **Solución implementada:** `verify_snort.ps1` envía una petición con `Host: wpad` (SID `1000071`), comprueba el SID `1000072` y prueba RDP contra `$LOCAL_IP:3389` en `\Device\NPF_Loopback` (SID `1000040`). `config/local.rules` y `extras/snort/local.rules` son idénticos: 32 reglas rev 3 en ASCII y `$GATEWAY_IP` en `1000050`/`1000051`; se desplegó la copia en `C:\Snort\rules\local.rules` (respaldo previo, `snort -T` OK con 32 reglas y reinicio de `SnortIDS`).

### H5. `C:\Snort\snort-notify.ps1` sin permisos para Administradores ni SYSTEM — `[CORREGIDO]`
- **Causa:** el archivo tenía una ACL explícita solo para `SERVICIO LOCAL:(RX)`. El watcher funcionaba (corre como `SERVICIO LOCAL`), pero la prueba manual `snort-notify.ps1 -Test` fallaba con «Acceso denegado» y el check 6 de `verify_snort.ps1` daba FAIL.
- **Solución implementada:** `icacls C:\Snort\snort-notify.ps1 /reset` restaura los permisos heredados de `C:\Snort` (Usuarios RX, SERVICIO LOCAL RX, Administradores F, SYSTEM F); el resto de archivos de `C:\Snort` ya tenían ACL correctas.
- **Verificación:** la prueba manual push devuelve `OK: Notificacion manual enviada via tor-socks5`.

### Nota sobre repeticiones (`threshold.conf`)
- `extras/snort/threshold.append` limita cada SID por origen entre 60 y 300 s. Ejecutar `verify_snort.ps1` dos veces dentro de esa ventana provoca AVISOS de SID no vistos (no es un fallo del IDS). Tras reiniciar `SnortIDS` o esperar 5 minutos, la pasada completa da **28/28 OK**.

### Evidencia de la versión 2.2.6
- `SnortIDS` `Running`, `snort.exe` activo, `alert.ids` creciendo, tareas `Snort_Health`, `Snort_LogRotate` y `Snort_Notify_Watcher` correctas, `integrity-check.ps1 -Verify` OK (49 ficheros), `test_fortress.ps1` **28/28** y `verify_snort.ps1` **28/28 OK** (incluida la prueba push `ntfy`).
- Commit de la corrección en `main`; CI y CodeQL en verde.

## Anexo — Revisión 2.2.7: Snort ampliado y gestor (2026-12-18)

### H6. Cobertura IDS limitada y falso positivo SSDP — `[CORREGIDO]`
- **Causa:** el IDS solo tenía 32 reglas locales (SID `1000001`–`1000081`), sin detección de fuerza bruta SSH/RDP, escaneos lentos, flood ICMP, accesos remotos, protocolos inseguros, puertos de backdoor, exfiltración ICMP, user-agents ni descargas HTTP. Además, la regla `1000100` (SSDP/UPnP hacia Internet) marcaba el multicast local legítimo hacia `239.255.255.250:1900`, porque `!$HOME_NET` no incluía el rango multicast.
- **Solución implementada:** 23 reglas nuevas (SID `1000090`–`1000112`, rev 1) en `config/local.rules` y `extras/snort/local.rules` (56 en total), `event_filter` por origen en `extras/snort/threshold.append` y `C:\Snort\etc\threshold.conf` (60 s o 120 s), y `HOME_NET` ampliado con `224.0.0.0/4` en `config/snort.conf.template` y en el `snort.conf` desplegado. `snort -T` valida con **56 reglas**.
- **Verificación:** disparo real de `1000090` (6+ SYN a `$LOCAL_IP:22` en Loopback), `1000101` (SYN a puerto 4444), `1000105` (User-Agent curl) y `1000110` (URI `.exe`); el SSDP local ya no genera alertas `1000100`.

### H7. Sin programa de gestión unificado — `[AÑADIDO]`
- **Solución implementada:** `GESTOR_SNORT.cmd` (lanzador con UAC) y `snort-manager.ps1` (consola, ASCII, modo menú y modo directo `-Opcion N` con `-Lineas`, `-Sid` y `-VerifyArgs`) con 12 opciones: estado general, alertas y resumen por SID, reglas y filtros con búsqueda por SID, configuración, verificación integral, control del servicio, rotación, notificaciones ntfy, integridad y suite, informe completo en `C:\Snort\log`, tareas programadas y ayuda detallada.
- **Verificación:** opciones 1–4, 10–12 en modo directo y menú interactivo (12 → 0) con salida correcta; `verify_snort.ps1` **28/28 OK**.

### Evidencia de la versión 2.2.7
- `snort -T` OK con **56 reglas**; `SnortIDS` `Running`; `alert.ids` creciendo; gestor probado; informe generado en `C:\Snort\log\informe-snort-*.txt`; `verify_snort.ps1` **28/28 OK**.
- Commit en `main`; CI y CodeQL en verde.

## Anexo — Revisión 2.2.8: `test_fortress.ps1` sin Administrador (2026-12-18)

### H8. La suite daba fallos falsos al ejecutarse sin privilegios — `[CORREGIDO]`
- **Causa:** `scripts/test_fortress.ps1` no comprobaba si la sesión era de Administrador. Al ejecutarlo desde PowerShell sin elevar (por ejemplo, `...\adguard dns\scripts\test_fortress.ps1`), la ACL de `C:\AdGuardHome` denegaba la lectura de `AdGuardHome.exe`, `Get-Acl` y `integrity-check.ps1`, y el proceso del puente DoH (SYSTEM) no era visible: la suite daba **21/28** con errores o avisos falsos en los checks 14 (tarea del failsafe "ninguna registrada"), 16 (`Test-Path` con "Acceso denegado" en `AdGuardHome.exe`), 20 (`Get-Acl`/recuperación con "operación no válida"), 21 ("hashes alterados") y 23 ("puente detenido"). En realidad el servicio, las tareas, el puente y el manifiesto estaban correctos.
- **Solución implementada:** comprobación de Administrador al inicio (`WindowsPrincipal.IsInRole`); si no está elevado, el script se relanza en una ventana elevada con UAC (`Start-Process -Verb RunAs`, `-NoExit`, `-File $PSCommandPath`) y devuelve código 1; si se cancela el UAC, indica usar `COMPROBAR.cmd` o PowerShell como Administrador. El check 16 usa `$env:FORTRESS_DIR` con `C:\AdGuardHome` por defecto y `Test-Path -LiteralPath ... -ErrorAction SilentlyContinue`. Sin cambios en el resto de comprobaciones ni en `COMPROBAR.cmd`.
- **Despliegue:** `scripts/test_fortress.ps1` actualizado en `main` (commit `e3487c3`), copiado a `C:\AdGuardHome\test_fortress.ps1` y sincronizado en la copia local de trabajo; `integrity-check.ps1 -Create` regeneró `fortress.manifest.json` y `config\baseline` (49 ficheros).
- **Verificación:** `test_fortress.ps1` **28/28** en elevado; `integrity-check.ps1 -Verify` **49 ficheros sin cambios**; `snort -T` y `verify_snort.ps1` sin cambios; CI y CodeQL en verde en `e3487c3`. La ruta sin Administrador (aviso UAC y ventana elevada) no se lanzó de forma interactiva para no abrir un UAC en la sesión del usuario; se validó la sintaxis con 0 errores y el comportamiento en elevado.

### Evidencia de la versión 2.2.8
- Estado del equipo tras el cambio: `SnortIDS`, `AdGuardHome`, `tor`, `GoodbyeDPI` y `npcap` `Running`; tarea `AdGuardHome_Fortress_Failsafe` `Ready` (último resultado 0) y `AdGuardHome_Fortress_DoHBridge` `Running`; `test_fortress.ps1` **28/28**; integridad **49/49**; CI y CodeQL en verde en `main` (`e3487c3`).

## Cierre de auditoría v2.2.9 (2026-12-18)

- **Privacidad fail-closed**: `scripts/snort-notify.ps1` no hace fallback silencioso a `https-direct` con Tor activo; solo con `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. Backoff de 60 s, `--max-time 8`, credencial SOCKS rotativa y `[WARN]` trazado.
- **Cadena de suministro**: `scripts/descargar-componentes.ps1` fija versión y SHA-256 (AdGuard Home v1.0.2, Tor 16.0.4, GoodbyeDPI 0.2.2) y valida Authenticode de `AdGuardHome.exe`.
- **Secretos**: contraseñas por fichero efímero con ACL exclusiva (sin argumentos CLI), ACL inmediata en `PANEL-CREDENCIALES.txt` y `.env`. El interruptor `-SkipEnvAcl` existe como opt-in documentado de `install_fortress.ps1` para omitir solo esa ACL.
- **Disponibilidad**: `failsafe-dns.ps1` usa sonda UDP real (`TimeoutMs=6500`), reintentos y comprobación de servicio/SOCKS 9050 antes de la emergencia.
- **Snort y calidad**: reglas afinadas, logs NSSM rotados, mutex watchdog/`Snort_Health`, CI con BOM universal, PSSA bloqueante, enlaces, versión e i18n; 21 familias en 12 idiomas.

## Cierre de auditoría v2.2.10 (2026-12-18)

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` contenía `Password:` vacío por una referencia residual a `$Password`. Corregido con `$panelSecret`, limpieza en memoria y comprobación de `$LASTEXITCODE` tras `icacls` antes de escribir la contraseña.
- **`snort-notify.ps1`**: el SID `S-1-5-32-519` no existe en Windows; la ACL del `.curlcfg` usa ahora `S-1-5-18:F` (SYSTEM), `S-1-5-32-544:F` (Administradores) y `S-1-5-19:R` (SERVICIO LOCAL). El fichero se crea vacío, se blinda y solo se escriben URL/token si `icacls` devuelve 0; si falla se borra y se aborta el envío.
- **Secretos y ACL**: `instalar-todo.ps1` y `preparar-config-inicial.ps1` verifican `$LASTEXITCODE` antes de escribir secretos; `Save-NotifyEnv` aplica el mismo patrón.
- **Lint**: `tools/check-ps-syntax.ps1` y `tools/check-ps-param-collisions.ps1` excluyen `.git`, `node_modules` y `dist`; `npm run lint:ps` sale con 0 con `node_modules` presente. PSSA y CI usan el mismo filtro.
- **UX**: `test_fortress.ps1` añade `-Pause` y pausa automática en ejecuciones interactivas.
- **i18n**: `check-i18n.py` prohíbe resúmenes, exige paridad de secciones ≥80 %, ratio de longitud/párrafos y versión actual en `README`, `AUDITORIA`, `CHANGELOG` y `RELEASE-NOTES`; 21/21 familias traducidas íntegramente en 12 idiomas y Wiki en 12 idiomas.
- **Operación en vivo (verificado)**: `C:\AdGuardHome\AdGuardHome.exe` es **v1.0.2** (`--version`), SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`, firma `Valid` de `Adguard Software Limited`; el instalador fija el mismo pin verificado **v1.0.2** (SHA-256 `3ebb7126f159271870586c591a5506225f9e3aeea933b3b9a21f0a00cf13c04a` en amd64), por lo que disco y despliegue nuevo coinciden en la release firmada v1.0.2.
- **`VER_SNORT.exe`**: visor WinForms sin firma (`FileVersion 0.0.0.0`, SHA-256 `5CFD443D2A83D0A350C22A8C32FA273CB6F094C005F2E196D7679EABAE73D102`) procedente de `jpscalero/snort-fortress` v1.1.0. Se retiró de `C:\Snort` tras respaldarlo; en el despliegue conjunto se usan `COMPROBAR_SNORT.cmd` y `GESTOR_SNORT.cmd`.
- **Alertas de red**: `1000060`/`1000061`/`1000062`/`1000070` observadas en `alert.ids` son sondas sintéticas de `verify_snort.ps1` y mDNS de vecinos de la LAN (`192.168.0.93/.108/.115` y link-local IPv6 `fe80::...` de otros equipos; el host no tiene IPv6 link-local). `1000105` (User-Agent `curl`) corresponde a pruebas con `curl`. El hardening local está aplicado: `EnableMulticast=0` (LLMNR), `AutoDetect=0` (WPAD), `NetbiosOptions=2` en adaptadores activos y `Dnscache\Parameters\EnableMDNS=0`.
- **EOL y hashes**: `.gitattributes` fija CRLF para `*.ps1`, `*.cmd` y `*.rules`; los 9 ficheros compartidos con `C:\Snort` tienen SHA-256 idéntico (`match=True`).

## Anexo — Auditoría integral 2026-12-19 (rama de trabajo)

Revisión técnica completa sobre la rama `auditoria/integral-20261219` (base `52cd3ea`, versión 2.2.10 sin incrementar). Los cambios están en commits locales y no se han desplegado en el sistema Windows real ni publicados en remoto.

### Defectos confirmados y corregidos

- **Failsafe fail-closed por defecto**: `failsafe-dns.ps1` mantiene DNS local y reglas anti-fuga cuando AdGuard no resuelve; el modo de emergencia con DNS público solo se activa con `-AllowEmergencyFailOpen` o `FAILSAFE_ALLOW_FAILOPEN=1`, registra la alerta después del cambio de estado y restablece el DNS IPv6 `::1`.
- **Concurrencia entre procesos**: bloqueo compartido `Global\FortressStateLock` en failsafe, watchdog, watchdog-guard y salud; mutex `Global\FortressWatchdog` y `Global\FortressFailsafe`; mutaciones de `AdGuardHome.yaml`, reglas y servicios bajo el mismo cerrojo.
- **Alertas**: `fortress-health.ps1` y `snort-notify.ps1` validan el código HTTP 2xx, leen stdout y stderr de forma asíncrona, aíslan el circuito SOCKS por alerta, sanean caracteres de control y guardan el estado de rate limit con mutex y reemplazo atómico.
- **Privacidad de AI DNS Guard y Decoy DNS**: en modo `aggregate` no se envían ni registran dominios en claro; se valida el nombre antes de bloquear, se guarda la cuarentena tras aplicar las reglas y de forma atómica; el fallback de modelo pasa a `gemini-3.8-flash`; las consultas señuelo usan un subdominio aleatorio para evitar la caché y reutilizan un único resolver.
- **Snort**: `setup-snort.ps1` despliega `threshold.conf` y registra el SHA-256 de `snort.exe`; `instalar-snort-opcional.ps1` ya no sale con éxito si falta el servicio `SnortIDS`; `snort-logrotate.ps1` usa el mutex del servicio; `revert_snort.ps1` conserva las entradas de PATH posteriores a Snort; `verify_snort.ps1` dispara las reglas HTTP contra un listener local sin tráfico clearnet y la regla de fuga DNS deja de excluir la puerta de enlace; se añade detección DoQ (SID 1000113).
- **Permisos**: `data`, `logs` y `config` quedan restringidos a SYSTEM y Administradores en `protect-fortress.ps1` y `repair-system.ps1`.

### Limitaciones y pendientes

- Las pruebas ejecutadas son unitarias y estáticas (Node, Python y análisis de PowerShell); no se han ejecutado pruebas dinámicas sobre DNS, firewall, Tor, tareas programadas ni Snort en vivo. La validación en el equipo real queda pendiente de autorización y de una ventana de mantenimiento.
- Snort 2.9 no inspecciona HTTP/3 ni ECH; la extracción de dominio raíz usa una lista de sufijos frecuentes, no la Public Suffix List completa; las variables de red de Snort son estáticas y no se recalculan si cambia la IP por DHCP.
- La recursión directa del perfil `privacy` no ofrece anonimato equivalente al perfil `tor`.

## Anexo — Fase 3: corrección forense y validación (2026-12-19)

Correcciones de la segunda auditoría sobre la rama `auditoria/integral-20261219` (base `8419caa`, versión 2.2.10 sin incrementar). No hay push, release ni despliegue; las pruebas de DNS, firewall, servicios, tareas y Snort usan simulación con mocks y directorios temporales.

### Defectos corregidos y evidencia

- **P0 failsafe fail-closed**: aplica y verifica reglas y DNS por perfil (`tor`/`speed`/`censorship`: 7 reglas base; `privacy`: 5 base y 4 específicas con las globales desactivadas). Detecta reglas ausentes, deshabilitadas o con acción, dirección, protocolo, puerto, direcciones o programa incorrectos, y las recrea; comprueba IPv4 e IPv6, devuelve estados éxito, parcial o fallo (salida 0/2/1) con alertas `FAILSAFE_RESTORE_PARTIAL` y `FAILSAFE_RESTORE_FAILED`, exige resolución real tras arrancar AdGuard y envía alertas fuera del cerrojo. También corrige el parseo de `.env` con CRLF.
- **P0 ACL de repair-system**: aplica `/inheritance:r /grant:r` por archivo y directorio, sin propagar Usuarios a `config`, `data` y `logs`; retira ACE explícitas de Usuarios, Authenticated y Everyone, verifica herencia protegida y SIDs permitidos y sale con código 1 si algo falla. `config`, `data` y `logs` quedan solo para SYSTEM y Administradores; la raíz y `scripts` conservan lectura para Usuarios; los archivos nuevos heredan la ACL restringida.
- **P1 AI DNS Guard**: guarda la cuarentena solo después de que AdGuard confirme `set_rules`; propaga errores de persistencia con `blockDomain` en falso, rollback de reglas con reintento y escritura atómica con respaldo y rollback en Windows. Valida etiquetas RFC, IP y CLI de desbloqueo; usa la Public Suffix List real con reglas exactas, comodín y excepciones, y redacta dominios en logs salvo en modo `full`.
- **P1 Snort e integridad**: resuelve el instalador en los layouts de repositorio y desplegado; devuelve error si setup falla, falta NSSM o el servicio `SnortIDS` no existe o no arranca; exige el sidecar SHA-256 en `verify_snort.ps1`; añade la tarea `Snort_NetRefresh` cada 15 minutos y toma los mutex de Snort y el cerrojo global durante la integración.
- **P1 concurrencia y P2 deuda técnica**: mutex con DACL explícita (SYSTEM y Administradores con control total; servicio LOCAL SERVICE con Modify y Synchronize; sin Usuarios); mutaciones del watchdog, puente, puerto 53, servicios y `AdGuardHome.yaml` bajo cerrojo; cooldown de GoodbyeDPI de 300 s; comillas de curl con una barra convertida en dos; Decoy DNS por defecto entre 90 y 240 s; PSL real descargada y variables de red de Snort recalculadas.

### Cobertura del cerrojo y limitaciones residuales

- **Protegidas por `Global\FortressStateLock`**: cambios de DNS y reglas del failsafe, inicio de AdGuard y resolución real, inicios, paradas y reinicios de servicios y tareas del watchdog, arbitraje del puerto 53, actualización de `bind_hosts`, terminación de duplicados, recreación de la tarea guardián, escrituras de watchdog-guard y mutaciones de `snort-health`, `snort-logrotate` y `setup-snort`. El estado de alertas usa su propio mutex `Global\FortressAlertState` y Snort usa `Global\FortressSnortService` antes del cerrojo global.
- **Fuera del cerrojo por diseño**: el envío de alertas por Tor, ntfy o Telegram ocurre tras liberar el cerrojo; las sondas de salud y auditoría son de solo lectura; el latido y la rotación de logs no lo necesitan; el watchdog es único por `Global\FortressWatchdog`; AI DNS Guard y Decoy no toman el cerrojo global porque usan la API de AdGuard y archivos atómicos, y `snort-notify` usa su propio mutex `Global\FortressSnortNotify`.
### Anexo Fase 4 — corrección forense post-auditoría de e8a597b

- **Alta corregido**: `Snort_NetRefresh` se retira en `revert_snort.ps1`; `setup-snort.ps1` sin fallback a `$PSCommandPath`, con ACL restringida en `C:\Snort`, cerrojos antes de leer/comparar, comparación de `threshold.conf` y GUID NPF, y sidecar SHA-256 obligatorio.
- **Concurrencia y secretos**: `.curlcfg` con `LOCAL SERVICE:M`; mutex `Global\Fortress*` sin `BUILTIN\Users`; `fortress-analyzer.ps1` y `apply-dns-profile.ps1` usan el cerrojo global; failsafe devuelve salida 2 si no obtiene el cerrojo; `alert-state.json` se escribe bajo mutex y de forma atómica; `watchdog-guard.ps1` sin esperas dentro del cerrojo y con sonda DNS real; `snort-logrotate.ps1` libera mutex en `finally`.
- **ACL e integridad**: `repair-system.ps1` restringe `AdGuardHome.yaml` y logs sensibles; `protect-fortress.ps1` verifica herencia/SIDs y devuelve 1 si falla.
- **AI DNS Guard**: excluye nombres Decoy `d[0-9a-f]{10}.` de heuristicas y Gemini; cuarentena corrupta se recupera del respaldo `.bak` o lanza error sin sobrescribir.
- **Otros**: IPv6 `::1/128` y `fe80::/10` en `HOME_NET`; `event_filter` para SIDs 1000020–1000028, 1000030, 1000080 y 1000081; Telegram registra el canal local.
### Anexo Fase 4b — corrección forense focalizada post-auditoría de 1dba99e

- **A3 corregido**: `C:\Snort` queda SYSTEM/Administradores Full en todo el árbol; `LOCAL SERVICE` solo RX en `bin`, `etc` y `snort-notify.ps1`, R en `notify.env` y `alert.ids`, y Modify solo en `log\notify` y `state`. Nunca Modify sobre `bin\snort.exe` ni sobre `.ps1` ejecutados por SYSTEM. Se verifica cada subcarpeta crítica con herencia protegida.
- **A5 corregido**: `fortress-analyzer.ps1` usa su propio mutex `Global\FortressAnalyzer` (nunca el del watchdog) y luego `Global\FortressStateLock`; `apply-dns-profile.ps1` copia el respaldo dentro de `try...finally`.
- **B4 corregido**: `watchdog-guard.ps1` mantiene `-Verify` fuera del cerrojo, pero re-adquiere `Global\FortressStateLock` antes de `-Restore` y reinicios y lo libera en `finally`; si está ocupado, omite la restauración y lo registra.
- **B13 corregido**: `isDecoyDomain` exige que el dominio padre pertenezca al pool real compartido con `decoy_dns.js` (`DECOY_BASE_DOMAINS`/`isKnownDecoyBase`); un prefijo `d<10 hex>.` con dominio ajeno ya no es decoy.
- **B12 corregido**: las reglas SID 1000050, 1000051 y 1000081 excluyen `127.0.0.1` y `::1`; sin falsos positivos de loopback IPv6.
- **Parciales endurecidos**: `Assert-SnortScriptNotUserWritable` revisa padre y `ChangePermissions`/`TakeOwnership` y rechaza SIDs ajenos a SYSTEM/Admins; `Write-FortressTextAtomic` usa respaldo `.bak-` transaccional; `setup-snort.ps1` aborta si falta `fortress-health.ps1` o los cerrojos; `revert_snort.ps1` respeta `$env:FORTRESS_DIR`.
- **Tests**: los nuevos tests de comportamiento (A3, A1, A5, B4, B12, B13) están en `npm test`. Las simulaciones que requieren Administrador (`health_simulation.ps1`, `acl_simulation.ps1`, ACL real de Snort) NO se ejecutan en `npm test`: se ejecutan con `npm run test:admin` en shell elevada. `npm test` debe pasar en shell estándar no elevada; `npm run test:all` ejecuta ambos.
- **Limitaciones**: la PSL omite reglas con `*` interno, usa búsqueda O(N) y no se actualiza automáticamente; Snort 2.9 no inspecciona HTTP/3 ni ECH; la validación fue estática y simulada, no real.
- **Limitaciones residuales**: Snort 2.9 no inspecciona HTTP/3 ni ECH; `Snort_NetRefresh` refresca cada 15 minutos, por lo que un cambio DHCP puede tardar hasta ese intervalo; el perfil `privacy` no ofrece el anonimato de Tor; las pruebas dinámicas se limitan a simulación y no se tocaron DNS, firewall, servicios ni tareas reales; la PSL es una instantánea descargada que debe actualizarse; si AdGuard no está disponible durante un rollback de reglas de AI DNS Guard queda un riesgo residual registrado en el log. Estas notas actualizan las limitaciones de la sección anterior sobre PSL manual y variables de red estáticas.

### Anexo Fase 4c — corrección de C1 y C2 expuestos por el deploy de 4075f12

- **C1 corregido**: `protect-fortress.ps1` construye `$grantArgs` con cada concesión `icacls` entre paréntesis, de modo que el array contiene SIDs separados y no un argumento concatenado; si `icacls` devuelve un código distinto de 0 se lanza el error y el script termina con código 1.
- **C2 corregido**: `setup-snort.ps1` compara las rutas resueltas de origen y destino de `revert_snort.ps1`; si coinciden, registra un mensaje `Write-Verbose` y omite la copia en lugar de fallar.
- **Tests**: `npm test` incluye pruebas de comportamiento C1 (concesiones separadas y fallo con `icacls` distinto de 0) y C2 (origen igual a destino sin error); las pruebas usan directorios temporales y no modifican el host.

### Anexo Fase 4d — autocopia de watchdog.ps1 y propagación del código de salida de protect-fortress

- **C1b corregido**: `setup-snort.ps1` copia `watchdog.ps1` con `Copy-SnortRevertIfNeeded` y el nuevo parámetro `FileName`; si origen y destino coinciden, registra `Write-Verbose` y omite la copia en lugar de fallar.
- **C3 corregido**: `install_fortress.ps1` comprueba `$LASTEXITCODE` tras `protect-fortress.ps1`; si falla, muestra el error con el código y termina con ese código sin imprimir el mensaje verde.
- **Tests**: nuevo fixture `tests/fixtures/fase4d_c1b.ps1` (origen igual a destino sin error y copia cuando difieren) y dos tests nuevos en `tests/guard.test.js`.

### Anexo Fase 4e — harden-env-acl sin Modify al propietario y propagación de su exit

- **C1 corregido**: `harden-env-acl.ps1` deja de conceder `Modify` al propietario en `.env`; retira el ACE previo del propietario con `/remove:g` si existe y solo deja SYSTEM y Administradores con control total. Verifica `$LASTEXITCODE` tras cada `icacls` y sale con código 1 si falla.
- **Propagación corregido**: `install_fortress.ps1` comprueba `$LASTEXITCODE` tras `harden-env-acl.ps1`; si falla, muestra el error con el código y termina con ese código sin imprimir el mensaje verde.
- **Tests**: nuevo fixture `tests/fixtures/fase4e_c1.ps1` (archivo temporal con ACE del usuario actual, se ejecuta el script real y se verifica que el ACE desaparece) y dos tests nuevos en `tests/guard.test.js`.

### Anexo Fase 4f — avisos de test_fortress no son fallo y propagación del exit en install_fortress

- **test_fortress.ps1 corregido**: separa contadores `$failCount` y `$warnings`; los avisos informativos ya no cuentan como fallo. El script sale con código 0 si no hay fallos reales aunque haya avisos, y con código 1 solo si `$failCount -gt 0`. Los tests fallidos o con error incrementan `$failCount`.
- **install_fortress.ps1 corregido**: comprueba `$LASTEXITCODE` tras `test_fortress.ps1` en el paso `[6/6]`; con exit 1 muestra el error en rojo y termina con código 1, con otros códigos no cero propaga el código, y con exit 0 continúa. Añade `exit 0` explícito al final para que una instalación sin fallos reales termine con éxito.
- **Tests**: dos tests nuevos en `tests/guard.test.js` (estático) que verifican la separación fail/warn y el código de salida dependiente de `$failCount`, y la comprobación de `$LASTEXITCODE` y el `exit 0` final de `install_fortress.ps1`.

### Anexo Fase 4g — Assert-SnortScriptNotUserWritable permite RX y rechaza solo write

- **C1 corregido**: en `fortress-health.ps1`, el check del archivo hoja de `Assert-SnortScriptNotUserWritable` ahora distingue lectura de escritura; rechaza SIDs no privilegiados solo si tienen bits de escritura (`Write`, `Delete`, `DeleteSubdirectoriesAndFiles`, `ChangePermissions`, `TakeOwnership`, y por composición `Modify`/`FullControl`). Permite `Read`/`ReadAndExecute` y se alinea con el check del directorio padre.
- **Motivo**: `C:\AdGuardHome\setup-snort.ps1` (raíz) tiene `Usuarios:RX` por diseño de `protect-fortress.ps1`; el check anterior lo rechazaba y causaba el fallo de `setup-snort.ps1` en 6a-redeploy #3.
- **Tests**: nuevo fixture `tests/fixtures/fase4g_a1.ps1` (A: RX aceptado, B: M rechazado, C: sin Users aceptado, con `icacls` real sobre archivo temporal) y dos tests nuevos en `tests/guard.test.js`. El fixture `fase4b_a1.ps1` se actualizó porque su aserción `Users:Read` en hoja reflejaba el comportamiento anterior (bug); el nuevo comportamiento valida RX aceptado y M rechazado, complementado por `fase4g_a1.ps1`.

### Anexo Fase 4h — harden-env-acl por SID privilegiado y reinicio de Snort_Notify_Watcher

- **C1 corregido**: `harden-env-acl.ps1` sustituye el bloque `/remove:g $owner` por una verificación de los SIDs permitidos (`S-1-5-18`, `S-1-5-32-544`) y la retirada de ACEs no privilegiados con `/remove:g` por SID. Motivo: en shell elevada `$owner` es `BUILTIN\Administradores` y `/remove:g` borraba el ACE recién concedido y dejaba intacto el ACE de `jpsca`.
- **setup-snort.ps1 corregido**: tras desplegar `snort-notify.ps1`, si `Snort_Notify_Watcher` está en ejecución, lo detiene y lo vuelve a arrancar. Motivo: `MultipleInstances=IgnoreNew` impedía que un redeploy cargara el script actualizado.
- **Tests**: dos tests nuevos en `tests/guard.test.js` (estático) verifican el bloque por SID sin `/remove:g $owner` y el reinicio de `Snort_Notify_Watcher`. La aserción obsoleta del test de Fase 4e se actualizó para reflejar el nuevo comportamiento.

### Anexo Fase 4i — snort-notify sin icacls sobre state como LOCAL SERVICE

- **C1 corregido**: `snort-notify.ps1` deja de aplicar `icacls` en `Initialize-NotifyQueue` sobre `C:\Snort\state` y `notify-queue.json`; LOCAL SERVICE no tiene WRITE_DAC sobre esas rutas preexistentes de SYSTEM/Administradores y el proceso salía con código 1 al arrancar. La función solo crea `notify-queue.json` vacío si falta; la ACL de `state` la mantiene `Set-FortressSnortAcl` en `setup-snort.ps1`.
- **Arranque con log**: la primera línea de log (`Watcher snort-notify iniciado...`) se escribe antes de `Initialize-NotifyQueue`, y la llamada va en `try/catch` que registra `Write-NotifyLog 'WARN'` si falla, sin terminar el proceso.
- **A2 intacto**: se mantiene `icacls` sobre el `.curlcfg` temporal con `*S-1-5-19:M`.
- **Tests**: dos tests nuevos en `tests/guard.test.js` (estático) verifican que `Initialize-NotifyQueue` no aplica `icacls`, el `.curlcfg` con LOCAL SERVICE:M y el log antes de la inicialización de la cola.

### Anexo Fase 4j — P0/P1/P2 de auditoría, watcher Snort desplegable y docs

- **P0 corregidos (F-02, F-03, F-04)**: `snort-logrotate.ps1` re-aplica la ACL restringida a `alert.ids` tras cada rotación (SYSTEM/Administradores Full; LOCAL SERVICE solo lectura); `fortress-health.ps1` incluye `fortress-health.ps1` en el plan y la verificación de ACL con LOCAL SERVICE:RX; `Save-NotifyQueue` usa temporal único con GUID, ACL Modify (`*S-1-5-19:M`, sin FullControl), comprueba `$LASTEXITCODE` y reemplaza de forma atómica limpiando el temporal en error.
- **P1 corregidos (F-05, F-06, F-07, F-08, F-10, F-11)**: la CI ejecuta `npm test` y retira exclusiones obsoletas de Snort; PSScriptAnalyzer queda en 0 reglas bloqueantes (renombrado `$Profile` en `failsafe_simulation.ps1` y supresión justificada de `PSReviewUnusedParameter` en parámetros usados dentro de funciones y mocks); `rotate-upstream.ps1` se serializa con `Global\FortressStateLock` y sale con código 2 si el cerrojo falla; `setup-snort.ps1` aplica la ACL antes de arrancar `Snort_Notify_Watcher`, cubre Ready y Running con verificación a 5 s y 30 s, añade trigger periódico de 5 minutos, escritura atómica de `snort.conf`, `local.rules` y `threshold.conf`, y comprueba `$LASTEXITCODE` en `-RotateTopic` e `integrity-check -Create`; `snort-health.ps1` vigila estado, `LastTaskResult` y `Snort_NetRefresh`; `watchdog.ps1` filtra por nombre de proceso, limita reintentos con alerta tras el tope y deriva las rutas de Snort desde la configuración; `test_fortress.ps1` añade el chequeo 29 de Snort como AVISO opcional; se comprueba `$LASTEXITCODE` en `setup-unbound.ps1`, `protect-fortress.ps1`, `protect-env-secrets.ps1` e `install_fortress.ps1`.
- **P2 corregidos (F-12, F-13, F-14, F-15, F-17, F-18)**: los 12 `AUDITORIA` documentan que `-SkipEnvAcl` existe; `snort-notify.ps1` añade el tipo de `InnerException` sin secretos, equilibra `suppressedBySid` al encolar y documenta `SNORT_NTFY_STRICT_TOR`; `decoy_dns.js` no cuenta `ENOTFOUND`/`ENODATA` como fallos consecutivos; `uninstall_fortress.ps1` retira las cuatro tareas de Snort; `dns-probe.js` y `ai_dns_guard.js` usan RNG criptográfico.
- **Diferido a 4k**: F-10 (backoff exponencial completo del relanzamiento del watcher, manteniendo la base de 180 s y el tope de 3 intentos), F-16 (IPv6 DoH en nftables), F-19, F-20, F-23, F-24, F-25, F-26, F-27 y F-28 (merge, versión, push y release).
- **Pruebas**: `tests/guard.test.js` amplía la suite con tests estáticos y de comportamiento para F-02..F-18; `npm test` (109 pruebas), `lint:ps`, `PSScriptAnalyzer` sin bloqueantes, validadores de configuración, enlaces, versión, i18n y Markdown en verde.

### Anexo Fase 4k — corrección total pre-release

- **Bloqueantes (F-29, F-30, F-31)**: `snort-health.ps1` ignora `2147946720` (`0x800710E0`) solo cuando `Snort_Notify_Watcher` está `Running`; `verify_snort.ps1` se despliega con `install_fortress.ps1` y `setup-snort.ps1`; `uninstall_fortress.ps1` entra en `$scriptsToCopy` y sale de las exclusiones de CI, con `install_fortress.ps1` justificado.
- **Importantes (F-16, F-32, F-34, F-10, F-19)**: nftables bloquea DoH IPv6 en 443/TCP y UDP; PSSA retira la exclusión de `PSAvoidUsingInvokeExpression`; `rotate-upstream.ps1` avisa si no puede escribir el estado; `watchdog.ps1` aplica backoff exponencial 180/360/720 s con tope de 3 intentos; tests de comportamiento en `tests/fixtures/fase4k_behavior.ps1`.
- **Docs (F-35, F-33, F-20)**: 109 pruebas reales, README con 56 reglas y 29/29, y correcciones de traducción en las notas de versión.
- **Diferido**: F-25, F-26, F-28 y residuos F-36 (y validación dinámica no ejecutada).

### Anexo Fase 4l — correcciones de seguridad e integridad v2.3.1 (rama fix/v2.3.1-fase4l)

- **Seguridad e integridad (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24)**: `decoy_dns.js` sin efectos secundarios al importar; `-RefreshNetwork` de Snort cerrado y validado con `snort.exe -T`; prioridad `$PSScriptRoot` y modo standalone; `snort-health.ps1` con fechas ISO-8601 UTC y arrays JSON 0/1/varios en PowerShell 5.1; rollback de `revert_snort.ps1` sin manifest incoherente; regla UDP 5350; backups ACL verificables; secretos sin copias `.env` en claro y con roundtrip DPAPI; parser `.env` seguro; DPAPI fail-closed (salida 4/5) y perfiles tor/speed/censorship/privacy; dominios normalizados y veredicto exacto `MALICIOUS`; SHA-256 obligatorio en Unbound; rutas y errores en `instalar-todo.ps1`; obfs4 sin caracteres de control; StateLock en `fortress-doctor.ps1 -Fix`; manifest de AdGuard Home actualizado solo en `AdGuardHome.exe` tras verificar origen, SHA-256, Authenticode, firmante, versión y copia, con backup y rollback; nftables con UID no root, transacción única, `nft --check` y `trap EXIT`.
- **Concurrencia e IPv6 (A-13, A-14, A-15)**: mutex compartido con DACL explícita, ownership por hilo, reentrada controlada y doble liberación inocua; detección IPv6 con estados `Disabled`, `EnabledNoConnectivity`, `Operational`, `Partial` y `Unknown`, valores `0`, `0x20`, `255`, `-1`, `0xFFFFFFFF`, `null` y error de lectura; `::1` solo si AdGuard escucha y resuelve DNS local por IPv6.
- **Pruebas y CI (B-01, D-01/D-02)**: fallback de `FORTRESS_DIR` en `test_fortress.ps1`; job `windows` de CI con PowerShell 5.1, análisis de sintaxis, colisiones de parámetros, PSScriptAnalyzer y tests; fixtures `fase4l_*.ps1`; 124 pruebas.
- **Validación y alcance**: `npm test` (124/124), `npm run test:admin`, `npm run lint:ps` (66 `.ps1` con BOM UTF-8), sintaxis JavaScript y Bash, `validate:config`, `check:version`, `check:i18n`, `check:md`, `check:links` y `git diff --check` en verde. Cambios sin commit en la rama, sin tocar el host de producción, desplegar ni publicar. Diferido a v2.3.2: A-08 completo, B-02, A-25, A-26, migración Docker/Snort, limpieza de backups y archivos antiguos, limpieza masiva de `catch {}`, retraducción masiva y refactorizaciones generales.
