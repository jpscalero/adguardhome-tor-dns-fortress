# Changelog

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

Todos los cambios notables en este proyecto serán documentados en este archivo.

El formato está basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.0.0/), y este proyecto se adhiere a [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 2027-01-01

### Release 3.0.0 — Fortaleza DNS + Fortress XDR Local v4.5.2 + Snort 76 reglas + Renovación Integral

- **Fortress XDR Local integrado (`fortress-xdr/`, v4.5.2):** código fuente completo sin binarios/modelos pesados en Git: API loopback `127.0.0.1:18443` con Bearer 256-bit, 4 motores ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) con verificación SHA-256 fail-closed (`xdr_integrity.py`), 400 reglas Sigma, YARA lazy (TTL 120 s), lector **Sysmon nativo `wevtapi.dll`** sin subprocesos PowerShell (`xdr_sysmon.py`), `<NetworkConnect onmatch="exclude">` operativo en `sysmon-fortress.xml`, sensor **JA4 en streaming** (`tshark`), detector **DNS Bypass** (Sysmon 3 vs 22 + caché `Dnscache` + deduplicación 60 s), **Memscan RWX** compatible HVCI, **Grafo Temporal** anti-FP, filtro estricto de persistencia en registro y **LLM 8B bajo demanda** (`Foundation-Sec-8B` + Abogado del Diablo) con cerrojo `_start_lock`, limpieza de huérfanos `llama-server.exe` y **0 MiB VRAM en reposo**.
- **AI DNS Sentinel ampliado (`scripts/ai_dns_*.js`):** nuevos módulos `ai_dns_features.js` (18 señales: DGA, phishing/homoglifos, tunneling, Fast-Flux, beaconing), `ai_dns_baseline.js`, `ai_dns_feedback.js` (allowlist respetada), `ai_dns_llm.js` y `ai-fortress-triage.ps1`, con puente hacia Fortress XDR `:18443` y redacción estricta fuera de `AI_MODE=full`.
- **Snort IDS ampliado de 56 a 76 reglas (`config/local.rules`, `extras/snort/local.rules` y `threshold.append`):** 20 reglas nuevas (`SID 1000114`–`1000133`) validadas con `snort.exe -T` cubriendo fugas DoH TCP/UDP `443` y SNI, consultas DNS UDP sobredimensionadas (tunneling), ráfagas DNS TCP, fuga `.onion`, puertos C2 modernos (Cobalt Strike/Sliver/IRC), movimiento lateral (WinRM `5985/5986`, WMI/RPC `135`, SMB `445`, Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) y ráfagas NTP.
- **Endurecimiento ACL y estabilidad de red:** `Grant-Acl` (`scripts/repair-system.ps1`) y `Set-FortressPathAcl` (`scripts/fortress-health.ps1`) purgan automáticamente ACEs explícitas residuales de cuentas locales (`S-1-5-21-...`); mejoras de Fase 4l, Watchdog v3.1 escalonado y rotación reactiva en `doh-tor-bridge.js`.
- **CI/CD, CodeQL v4, documentación y Roadmap:** workflows actualizados a acciones Node 24 fijadas por SHA + **CodeQL v4 (JavaScript + Python)**, **174 tests automatizados** (`140` guard + `11` IA + `3` admin + `20` XDR pytest), renovación completa en 12 idiomas de `README`, `ARCHITECTURE`, `THREAT-MODEL`, `ROADMAP-5.0.0`, `SNORT_WINDOWS_INTEGRATION`, `AUDITORIA`, `RELEASE-NOTES` y Wiki de GitHub, más **28 RFC Issues (`#6`–`#33`)**, **5 Milestones** y `tools/sync-github-project.ps1`.

## [2.3.0] - 2026-12-21

### Release 2.3.0 — auditoría integral 3–4k

- **Resumen ejecutivo**: consolida las fases de auditoría integral 3, 4 y 4b–4k (más de 12 commits, de `1dba99e` a `87e2f21`) sobre la base 2.2.10, con privacidad fail-closed, ACL de Snort por ámbitos, cerrojos globales sin `Users`, DoH IPv6 en nftables y documentación en 12 idiomas.
- **Bloqueantes resueltos (F-01..F-31, por categoría)**: seguridad y privacidad (fail-closed por defecto, confirmación HTTP 2xx, saneo de cabeceras, aislamiento SOCKS); concurrencia y cerrojos (`Global\FortressStateLock`, watchdog, analizador y failsafe); permisos y despliegue (ACL estricta verificada, `$LASTEXITCODE` comprobado, `verify_snort.ps1` y `uninstall_fortress.ps1` desplegados); Snort (threshold, mutex, reglas y falsos positivos); y calidad (CI, PSSA, i18n anti-stub y validadores).
- **Cambios de comportamiento**: el failsafe es fail-closed por defecto y la emergencia exige `FAILSAFE_ALLOW_FAILOPEN=1`; la ACL de `C:\Snort` se aplica por ámbitos con RX en scripts; los mutex globales eliminan `Users`; `nftables-fortress.sh` bloquea DoH IPv6 en 443 TCP/UDP; `install_fortress.ps1` y `setup-snort.ps1` despliegan `verify_snort.ps1` y `uninstall_fortress.ps1`; PSScriptAnalyzer queda con 0 bloqueantes.
- **Nuevos archivos**: `config/public_suffix_list.dat` (PSL real para el centinela) y `verify_snort.ps1` desplegado en `C:\AdGuardHome` y `C:\Snort`.
- **Diferidos post-release**: F-25 (digests Docker), F-26 (riesgos inherentes), F-36 (limpieza del host) y 4k-mini-3 (4 observaciones menores).

## [2.2.10] - 2026-12-18

### Fases 4–4j — auditoría integral, watcher Snort desplegable y docs (2026-12-20)

- **Fase 4 (`1dba99e`)**: corrección forense de los defectos de la auditoría `e8a597b`: failsafe por perfil, ACL estricta en `repair-system.ps1` y `protect-fortress.ps1`, IPv6 en el failsafe, `event_filter` de Snort y documentación de las 7 reglas base en 12 idiomas.
- **Fase 4b (`4075f12`)**: corrección focalizada: cerrojo propio `Global\FortressAnalyzer` separado del watchdog, `fortress-health.ps1` y cerrojos obligatorios en `setup-snort.ps1`, y plan de ACL de Snort por ámbitos.
- **Fase 4c (`2cb25ea`)**: `protect-fortress.ps1` construye los argumentos de `icacls` con permisos separados y propaga el código de salida; `setup-snort.ps1` evita la autocopia de `revert_snort.ps1`.
- **Fase 4d (`bfaf825`)**: autocopia de `watchdog.ps1` mediante `Copy-SnortRevertIfNeeded -FileName`; `install_fortress.ps1` propaga el código de salida de `protect-fortress.ps1`.
- **Fase 4e (`4302a87`)**: `harden-env-acl.ps1` no concede Modify al propietario, retira su ACE y comprueba `$LASTEXITCODE`; `install_fortress.ps1` propaga el código de salida.
- **Fase 4f (`e445c48`)**: `test_fortress.ps1` separa fallos y avisos, y su salida depende solo de `$failCount`; `install_fortress.ps1` comprueba su salida y termina con `exit 0` explícito.
- **Fase 4g (`81e22e5`)**: `Assert-SnortScriptNotUserWritable` permite RX y rechaza solo permisos de escritura de SIDs no privilegiados.
- **Fase 4h (`73c30ac`)**: `harden-env-acl.ps1` retira ACEs por SID privilegiado y es agnóstico a la elevación; `setup-snort.ps1` reinicia `Snort_Notify_Watcher` al desplegar el script actualizado.
- **Fase 4i (`7a3744f`)**: `snort-notify.ps1` no aplica `icacls` sobre `state` ni la cola como LOCAL SERVICE; escribe el log de arranque antes de inicializar la cola y captura el fallo con `WARN`.
- **Fase 4j (esta rama)**: fixes P0/P1/P2 (F-02..F-15, F-17, F-18): ACL de `alert.ids` tras rotar, `fortress-health.ps1` en la ACL con RX, cola atómica con Modify, CI con `npm test`, PSSA sin bloqueantes, cerrojo en `rotate-upstream.ps1`, watcher arrancado tras la ACL con Ready/Running y trigger de 5 min, vigilancia de tareas Snort, `$LASTEXITCODE` en ACL e integridad, `InnerException` sin secretos, contador `suppressedBySid` equilibrado, `decoy_dns.js` sin contar `ENOTFOUND`/`ENODATA`, desinstalación de tareas Snort y RNG criptográfico; documentación en 12 idiomas y 109 pruebas. Diferido a 4k: F-16, F-19, F-20, F-23..F-28 y el backoff exponencial completo.
- **Fase 4l (esta rama)**: correcciones v2.3.1 (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-13, A-14, A-15, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24, B-01 y D-01/D-02): `decoy_dns` sin efectos al importar, `-RefreshNetwork` cerrado con `snort.exe -T`, IPv6 con estados y `::1` efectivo, mutex con ownership, backups ACL y secretos DPAPI fail-closed, manifest selectivo de AdGuard Home con backup y rollback, nftables atómico con `nft --check`, CI Windows y 124 pruebas. Diferido a v2.3.2: A-08, B-02, A-25, A-26 y refactorizaciones.
- **Fase 4k (esta rama)**: F-29/F-30/F-31 (despliegue de `verify_snort.ps1` y `uninstall_fortress.ps1`, falso positivo `2147946720` solo con watcher Running), F-16 (DoH IPv6 en nftables), F-32 (PSSA sin exclusión de `Invoke-Expression`), F-34 (avisos al escribir estado), F-10 (backoff exponencial 180/360/720 s), F-19 (tests de comportamiento), F-33/F-35/F-20 (docs 12 idiomas, 56 reglas, 29/29, 109 pruebas). Diferido: F-25, F-26, F-28 y F-36.


### Fase 3 — corrección forense y validación (2026-12-19)

- **Failsafe y ACL**: reglas verificadas por perfil y configuración, DNS IPv4/IPv6 con estados éxito, parcial y fallo, alertas fuera del cerrojo, resolución real tras arrancar AdGuard, parseo CRLF de `.env` y ACL estricta verificada en `repair-system.ps1` para `config`, `data` y `logs`.
- **AI DNS Guard, Snort y concurrencia**: cuarentena posterior a `set_rules` con rollback y escritura atómica, validación RFC y PSL real, logs redactados, instalación Snort en ambos layouts con fallo explícito sin servicio, sidecar SHA-256 obligatorio, `Snort_NetRefresh` cada 15 minutos, mutex con DACL explícita y cooldown de GoodbyeDPI.
- **Deuda técnica y pruebas**: comillas curl corregidas, Decoy DNS con menos ruido (90–240 s por defecto), variables de red Snort dinámicas, y 59 pruebas Node con simulaciones de AI Guard, failsafe, mutex, ACL y layouts Snort en `tests/fixtures`.

### Auditoría integral 2026-12-19 (rama de trabajo, sin publicar)

- **Failsafe y concurrencia**: fail-closed por defecto con opt-in explícito para emergencia (`FAILSAFE_ALLOW_FAILOPEN=0`), alerta tras el cambio de estado, reset de IPv6 `::1`, cerrojo compartido `Global\FortressStateLock` y mutex globales en failsafe, watchdog y watchdog-guard.
- **Alertas y estado**: validación HTTP 2xx, lectura asíncrona de stdout y stderr, aislamiento SOCKS por envío, saneo de cabeceras y curl, y escritura atómica de `alert-state.json` bajo mutex.
- **AI DNS Guard y Decoy DNS**: redacción de dominios en logs y modo aggregate, validación de nombres, cuarentena atómica tras `set_rules`, fallback `gemini-3.8-flash`, orden correcto de timestamps, subdominios aleatorios en Decoy DNS y resolver compartido.
- **Snort y permisos**: `threshold.conf` desplegado, SHA-256 de `snort.exe`, instalador sin catch-22, rotación con mutex, reversión de PATH no destructiva, verificación HTTP por loopback sin tráfico clearnet, regla DoQ 1000113, reglas de fuga sin `$GATEWAY_IP` y ACL de `data`, `logs` y `config` restringida.
- **Documentación**: ROADMAP actualizado a la base 2.2.10, anexo de auditoría en `AUDITORIA.md` y limitaciones conocidas (HTTP/3, ECH, PSL completa, variables de red estáticas). Sin cambios de versión ni publicación remota.

### Corregido (auditoría de cierre)

- **`scripts/asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` escribía `Password:` vacío porque la línea 164 seguía usando `$Password` (eliminada al migrar a `-InputFile`). Ahora usa `$panelSecret`, limpia la variable en memoria justo después de escribir el fichero y comprueba `$LASTEXITCODE` tras `icacls` (si falla la ACL, borra el fichero y aborta antes de escribir la contraseña).
- **`scripts/snort-notify.ps1`**: sustituido el SID inexistente `S-1-5-32-519` por `S-1-5-32-544:F` (Administradores) en la ACL del fichero temporal `.curlcfg`. El fichero se crea vacío, se blinda con `icacls` y solo se escriben URL/token si `$LASTEXITCODE` es 0; si no, se borra y se devuelve `acl-failed`. `Save-NotifyEnv` verifica también la ACL antes de escribir `notify.env`.
- **`scripts/instalar-todo.ps1` y `scripts/preparar-config-inicial.ps1`**: toda llamada a `icacls` sobre ficheros efímeros o `.env` comprueba `$LASTEXITCODE` antes de escribir secretos.
- **`tools/check-ps-syntax.ps1` y `tools/check-ps-param-collisions.ps1`**: excluyen `.git`, `node_modules` y `dist`, por lo que `npm run lint:ps` devuelve 0 con dependencias instaladas. La CI aplica el mismo filtro al parseo, BOM y PSScriptAnalyzer.
- **`scripts/test_fortress.ps1`**: nuevo parámetro `-Pause` y pausa final automática en ejecuciones interactivas (fuera de `COMPROBAR.cmd`/npm) para leer el resumen 28/28 antes de que se cierre la ventana elevada.
- **`tools/check-i18n.py` anti-stub**: prohíbe marcadores de resumen, exige paridad de secciones `##` (≥80 %), longitud y párrafos reales frente al español y comprueba que `README`, `AUDITORIA`, `CHANGELOG` y `RELEASE-NOTES` anuncian la versión actual en los 12 idiomas.
- **Traducciones completas**: reemplazados los 36 resúmenes `de`/`el`/`sv` por traducciones íntegras de las 12 familias y actualizadas las variantes `fr`/`zh`/`ru`/`pt`/`pl`/`it`/`ar` congeladas en 2.2.3; `README.en.md` recomienda `INSTALAR-TODO.cmd`; `AUDITORIA*.md` actualizada a v2.2.10.
- **Wiki**: 12 idiomas completos para todas las páginas técnicas (sin portadas resumen de 22 líneas), con barra selectora, Mermaid y enlaces internos validados.
- **Paridad y operación**: `.gitattributes` fija `*.ps1`, `*.cmd` y `*.rules` en CRLF y los hashes SHA-256 de `C:\Snort` coinciden al 100 % con el repo; `VER_SNORT.exe` (visor WinForms de `jpscalero/snort-fortress` v1.1.0, sin firma) se retiró de `C:\Snort` tras respaldarlo y se documenta; manifiesto regenerado con `C:\AdGuardHome\AdGuardHome.exe` v1.0.2 (firma válida de Adguard Software Limited) y pin del instalador y de Docker alineado a v1.0.2.

## [2.2.9] - 2026-12-18

### Corregido (seguridad y privacidad)

- **`scripts/snort-notify.ps1` fail-closed**: con `ViaTor` activo ya no hace fallback silencioso a `https-direct` (fuga de IP real a `ntfy`). El envío directo exige `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1` explícito; si Tor falla se registra `[WARN]` con código y eventos pendientes, con reintento limitado (`--max-time 8`), credencial SOCKS aleatoria (`IsolateSOCKSAuth`) y cooldown de 60 s. `config/.env.example` documenta `SNORT_NTFY_STRICT_TOR=1`.
- **Instalador verificado criptográficamente (`scripts/descargar-componentes.ps1`)**: versiones y SHA-256 fijados (AdGuard Home v1.0.2, Tor Expert Bundle 16.0.4, GoodbyeDPI 0.2.2) y validación Authenticode del firmante de `AdGuardHome.exe` (`Adguard Software Limited`) antes de extraer o desplegar; cualquier discrepancia aborta con código 1.
- **Cero secretos en línea de comandos**: `instalar-todo.ps1`, `asistente-adguard.ps1` y `preparar-config-inicial.ps1` reciben la contraseña por fichero efímero con ACL `SYSTEM`/`Administradores` destruido en `finally`; `PANEL-CREDENCIALES.txt` y `.env` nacen con ACL restringida. Se elimina `-SkipEnvAcl`.
- **Estabilidad (`scripts/failsafe-dns.ps1`)**: sonda UDP DNS real con `TimeoutMs=6500` (mayor que `upstream_timeout`), varias rondas con `ProbeAttempts`/`ProbeDelaySeconds` y comprobación extra de servicio y SOCKS 9050 antes de abrir reglas anti-fuga.
- **Snort unificado**: reglas `1000103` (`dsize:>512`) y `1000110`–`1000112` (`pcre` acotado a extensión real); `snort-logrotate.ps1` purga logs NSSM (conserva 10) y rota `snort-notify.log`; mutex `Global\FortressSnortService` entre `watchdog.ps1` y `snort-health.ps1`; `setup-snort.ps1` registra `Snort_Health` y `AdminOnly=1` en Npcap; `extras/snort/*` son wrappers de `scripts/`; `verify_snort.ps1` y `snort-manager.ps1` alineados con `jpscalero/snort-fortress` v1.1.0.
- **CI y PSSA**: BOM UTF-8 universal, `PSAvoidUsingPlainTextForPassword`/`PSAvoidAssignmentToAutomaticVariable`/`PSPossibleIncorrectComparisonWithNull`/`PSReviewUnusedParameter` en 0, `tools/check-version.py`, `tools/check-links.py` y `tools/check-i18n.py` integrados.
- **Documentación**: enlaces corregidos (`ROADMAP`, `LIMITS`), versión 2.2.9 coherente y cobertura de **12 idiomas** en las 21 familias documentales y en la Wiki.

## [2.2.8] - 2026-12-18

### Corregido

- **`scripts/test_fortress.ps1` sin Administrador producía fallos falsos (commit `e3487c3`)**: al ejecutarlo desde una consola de PowerShell no elevada, la ACL protegida de `C:\AdGuardHome` hacía fallar lecturas y consultas con "Acceso denegado" y la suite marcaba 21/28 aunque el equipo estuviera bien (AVISO en el check 14 "tarea del failsafe" sin tareas detectadas; ERROR en el check 16 al comprobar `AdGuardHome.exe`; ERROR en el check 20 en `Get-Acl`/recuperación; FAILED en el check 21 con "hashes alterados"; FAILED en el check 23 con "puente detenido"). Ahora el script comprueba si se ejecuta como Administrador (`WindowsPrincipal.IsInRole`) y, si no, se relanza en una ventana elevada con UAC (`Start-Process -Verb RunAs`, `-NoExit` para conservar la salida) y termina con código 1; si se cancela la elevación, indica usar `COMPROBAR.cmd` o PowerShell como Administrador. El check 16 usa `$env:FORTRESS_DIR` (por defecto `C:\AdGuardHome`) y `Test-Path -LiteralPath ... -ErrorAction SilentlyContinue` para no abortar por permisos. Sin cambios en el resto de comprobaciones ni en `COMPROBAR.cmd`.

### Verificado

- **Equipo real (2026-12-18)**: con el script elevado, `test_fortress.ps1` **28/28** e `integrity-check.ps1 -Verify` **49 ficheros sin cambios**; `integrity-check.ps1 -Create` regeneró `fortress.manifest.json` y `config\baseline` tras desplegar `C:\AdGuardHome\test_fortress.ps1`. CI y CodeQL en verde en `main` (`e3487c3`).

## [2.2.7] - 2026-12-18

### Añadido

- **23 reglas locales nuevas (`SID 1000090`–`1000112`, rev 1)**: fuerza bruta SSH (`1000090`) y RDP (`1000091`), escaneo de puertos comunes (`1000092`), barrido SYN (`1000093`) y flood ICMP (`1000094`) contra la máquina protegida; acceso remoto desde fuera de la LAN (`1000095`); salidas a Internet por Telnet (`1000096`), FTP (`1000097`), SMB (`1000098`), RDP (`1000099`), SSDP/UPnP (`1000100`) y VNC (`1000104`); puertos de backdoor/C2 salientes (`1000101`) y entrantes (`1000102`); exfiltración ICMP grande (`1000103`); user-agents `curl` (`1000105`), `wget` (`1000106`), PowerShell (`1000107`), `python-requests` (`1000108`) y `Go-http-client` (`1000109`); descargas `.exe` (`1000110`), `.ps1` (`1000111`) y `.bat` (`1000112`) por HTTP. Total: **55 reglas** en `config/local.rules` y `extras/snort/local.rules`.
- **Gestor de Snort IDS (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: programa de consola con 12 opciones (estado, alertas, reglas y búsqueda por SID, configuración, verificación, servicio, rotación, notificaciones ntfy, integridad, informe completo, tareas y ayuda detallada) y modo directo `-Opcion N` con `-Lineas`, `-Sid` y `-VerifyArgs`.
- **Filtros anti-ruido para las reglas nuevas**: `extras/snort/threshold.append` y `C:\Snort\etc\threshold.conf` limitan cada SID nuevo por origen (60 s para `1000090`–`1000095`, 120 s para `1000096`–`1000112`).
- **Multicast local en `HOME_NET`**: `config/snort.conf.template` usa `[__HOME_NET__,127.0.0.1/32,224.0.0.0/4]` para que el SSDP/UPnP de la LAN no coincida con `!$HOME_NET` y no marque la regla `1000100`.

### Corregido

- **Falso positivo SSDP/UPnP**: la regla `1000100` marcaba el tráfico local hacia `239.255.255.250:1900`; al incluir `224.0.0.0/4` en `HOME_NET` deja de alertar del multicast legítimo.

### Verificado

- **Snort 2.9.20 en producción (2026-12-18)**: `snort -T` OK con **55 reglas**; `SnortIDS` `Running`; disparo real comprobado de `1000090` (fuerza bruta SSH en Loopback), `1000101` (puerto 4444), `1000105` (User-Agent curl) y `1000110` (descarga `.exe`); el SSDP local ya no genera alertas `1000100`; `verify_snort.ps1` **28/28 OK**; gestor probado en modo directo (opciones 1–4, 10–12) y con menú interactivo.

## [2.2.6] - 2026-12-18

### Corregido

- **Verificación de Snort alineada con las reglas rev 3 (`verify_snort.ps1`)**: la prueba HTTP envía una petición con `Host: wpad` para activar el SID `1000071` (`content:"wpad"; http_header`), comprueba el SID `1000072` (`/wpad.dat` en `http_uri`) y mueve la prueba RDP (`1000040`) al Loopback contra `$LOCAL_IP:3389`, que es el destino real de la regla. Antes, RDP se probaba contra la puerta de enlace y WPAD con `Host: facebook.com`, así que ambos checks daban AVISO aunque las reglas funcionaban.
- **Reglas locales unificadas (`config/local.rules`, `extras/snort/local.rules`)**: ambas copias tienen las mismas 32 reglas rev 3 en ASCII y usan `$GATEWAY_IP` en las reglas de fuga DNS (`1000050`/`1000051`) en lugar de una IP fija; `scripts/setup-snort.ps1` y `scripts/instalar-snort-opcional.ps1` instalan el mismo conjunto.

### Verificado

- **Snort 2.9.20 en producción (2026-12-18)**: servicio `SnortIDS` (`Automatic`, `Running`), `snort.exe` activo, `alert.ids` creciendo, tareas `Snort_Health`, `Snort_LogRotate` y `Snort_Notify_Watcher` correctas, `integrity-check.ps1 -Verify` OK (49 ficheros) y `verify_snort.ps1` **28/28 OK**. Se restauraron los permisos heredados de `C:\Snort\snort-notify.ps1` (solo permitía `SERVICIO LOCAL` y bloqueaba la prueba push manual).

## [2.2.5] - 2026-12-18

### Corregido

- **Failsafe DNS con sonda de resolución real (`scripts/failsafe-dns.ps1`)**: además de comprobar que AdGuard Home abre el puerto 53 (TCP), hace una consulta DNS real (UDP 53 a `127.0.0.1`) de nombres conocidos. Si AdGuard responde pero no resuelve (puente DoH/Tor caído), pasa a **modo emergencia** (DNS público `1.1.1.1`/`1.0.0.1` y reglas anti-fuga desactivadas) para no dejar el equipo sin Internet; cuando vuelve a resolver, restaura solo el modo fortaleza (`127.0.0.1` + reglas). Antes, una caída de Tor con AdGuard vivo dejaba el DNS sin respuesta y el equipo sin Internet sin activar la emergencia.
- **Reinicio de Tor por salida fallida (`scripts/watchdog.ps1`)**: si la auditoría de extremo a extremo detecta la salida de Tor caída en 2 auditorías seguidas (aunque el puerto SOCKS5 9050 siga abierto), reinicia el servicio `tor` con una espera de 5 minutos entre reinicios. Antes solo se reiniciaba si el puerto 9050 estaba cerrado.

### Verificado

- **Equipo real (2026-12-18)**: la suite `scripts/test_fortress.ps1` da **28/28**. Se actualizaron los scripts desplegados que seguían en versiones anteriores (`install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1`, `integrity-check.ps1`), se regeneró el manifiesto SHA-256 con `integrity-check.ps1 -Create` (49 ficheros) y se actualizó `data\adguard-home.sha256` al binario firmado AdGuard Home v1.0.2. DNS, HTTPS, Tor, puente DoH y watchdog comprobados en funcionamiento.

## [2.2.4] - 2026-12-14

### Añadido

- **Instalación en un paso (`INSTALAR-TODO.cmd`)**: para principiantes. Descarga
  AdGuard Home, Tor y GoodbyeDPI desde sus páginas oficiales, completa el
  asistente de AdGuard Home por API (sin navegador), aplica la fortaleza,
  instala los servicios y comprueba el resultado. Snort es opcional y se
  pregunta al final.
- **`scripts/descargar-componentes.ps1`**: descarga y descomprime AdGuard Home,
  Tor Expert Bundle y GoodbyeDPI. Idempotente; admite `-SoloLista`.
- **`scripts/asistente-adguard.ps1`**: crea el usuario y la contraseña del panel
  con `/control/install/configure` y guarda las credenciales en
  `C:\AdGuardHome\PANEL-CREDENCIALES.txt`.
- **`scripts/instalar-todo.ps1`**: ejecuta los 8 pasos y escribe
  `instalar-todo.log`.
- **`scripts/instalar-snort-opcional.ps1`** y **`extras\snort\`**: integran
  Snort solo si ya está instalado. Si falta, muestran la guía y no fallan.
- **`LEEME-PRIMERO.txt`**: resumen de 4 pasos dentro del paquete.

### Cambiado

- Las traducciones pendientes de `SECURITY`, `CONTRIBUTING`, `docs/ROADMAP`,
  `docs/THREAT-MODEL` y `docs/LINUX` a 10 idiomas se incorporan al repositorio.

### Seguridad

- La contraseña del panel **ya no se escribe en los registros de instalación**
  (`instalar-todo.log`). Solo queda en `PANEL-CREDENCIALES.txt` y en
  `config\.env`.

## [2.2.3] - 2026-12-14

### Añadido

- **Integración nativa de Snort 2.9.x Win64 IDS en Windows 11 (`config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Despliegue en modo pasivo IDS sobre el adaptador físico LAN vía Npcap (`LoopbackSupport=1`, `checksum_mode: none`), coexistiendo con `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`) y `tor` (`127.0.0.1:9050`).
  - 27 reglas locales (`SID 1000001`–`1000081`) para dominios monitorizados, ICMP en LAN, escaneos Nmap (SYN/FIN/XMAS/NULL/Payload), SSH (`:22`), RDP (`:3389`), fugas DNS/DoT fuera de AdGuard/Tor, descubrimiento local (mDNS/LLMNR/NBT-NS) y ataques WPAD.
  - Servicio persistente `SnortIDS` con NSSM, supervisión y autorrecuperación en `scripts/watchdog.ps1`, rotación automática de logs (`snort-logrotate.ps1`), comprobador en 1 clic (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) y reversión limpia (`revert_snort.ps1`).
  - Notificaciones push cifradas con DPAPI (`LocalMachine`) y topic `ntfy` de alta entropía a través de Tor SOCKS5 (`snort-notify.ps1`), con *rate-limit* (20 s / 60 s por SID y tope de ráfaga) y sanitización de IPs internas IPv4/IPv6.

## [2.2.2] - 2026-12-02

### Añadido

- **Bootstrap de AdGuard Home `v1.0.0` verificado por SHA-256 (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**: descarga o actualiza automáticamente `AdGuardHome.exe` a `v1.0.0` validando su hash SHA-256 oficial, realiza respaldo/rollback y comprueba `--check-config` sin tocar `AdGuardHome.yaml`, `.env` ni `data/`.

### Cambiado

- **Docker actualizado a AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: actualiza la etiqueta fijada `adguard/adguardhome:v0.107.80` a `adguard/adguardhome:v1.0.0` y la imagen local `fortress-tor:2.2.2`.

### Corregido

- **Falso `AVISO` en el check 14 de `AdGuardHome_Fortress_Failsafe` (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: registra el disparador `-AtStartup` con `-RepetitionDuration` de 3650 días, ejecuta `AdGuardHome_Fortress_Failsafe` tras instalar para validar la primera ejecución como `SYSTEM`, y maneja `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) en el check 14 mostrando el código hexadecimal si hubiera un fallo real.

## [2.2.1] - 2026-12-01

### Corregido

- **Firewall compatible con perfil `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)**: corrige el bloqueo de salida `53/UDP+TCP` sobre `unbound.exe` al activar o verificar el perfil recursivo `privacy`, ajustando reglas por perfil (`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` y `--unbound-uid` en `nftables`).
- **Políticas anti-DoH y privacidad para Brave (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: extiende `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` y `WebRtcIPHandlingPolicy` a Brave (`HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`).
- **Endurecimiento de plantillas AdGuard Home y Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)**: desactiva `hostsfile_enabled` y `handle_ddr`, reduce `statistics.interval` a `24h`, y añade defensa anti-rebinding (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` y `harden-short-bufsize: yes` en Unbound.
- **Tor `torrc` según especificación (`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (Proposal 236), `MaxCircuitDirtiness 600` (10 min acorde con `IsolateSOCKSAuth`) y retirada del `CircuitBuildTimeout 10` ignorado por `LearnCircuitBuildTimeout`.
- **Centinela AI sin historial en claro y con cuarentena TTL (`scripts/ai_dns_guard.js`)**: `data/checked_domains.json` almacena únicamente hashes `hmac:` con sal y TTL 24 h (migrando ficheros heredados), y `blockDomain()` gestiona cuarentena acotada con caducidad (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **Auditor de listas externas (`scripts/audit-filter-lists.ps1`)**: inspecciona cachés de filtros en `data/filters` para detectar inyecciones `$dnsrewrite` o excepciones `@@` inesperadas.
- **Señuelo CSPRNG (`scripts/decoy_dns.js`)**: sustituye `Math.random()` por `crypto.randomInt` con distribución triangular acotada en el jitter.
- **Lanzadores sin riesgo de `PATH` hijack (`launchers/*.cmd`, `launchers/*.vbs`)**: elimina el fallback inseguro a `node` en `PATH` y busca solo rutas absolutas de confianza (fail-closed).
- **Endurecimiento Docker (`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**: añade `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, etiqueta fija `adguard/adguardhome:v0.107.80` e imagen `fortress-tor:2.2.1`.
- **Consistencia documental y finales de línea (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: `.gitattributes` para LF/CRLF deterministas, `SECURITY.md` íntegramente en español, documentación honesta de `privacy` (tráfico raíz `53/UDP` hacia ISP) y `Quad9 + Cloudflare` (configurable por `DOH_UPSTREAMS`), y sincronización de la Wiki de GitHub eliminando la mutación `ServiceDll`.

### Cambiado

- **Nuevo Roadmap unificado hacia la `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)**: sustituye y elimina los antiguos `docs/ROADMAP*.md` y `docs/ROADMAP-3.0.0*.md`, consolidando todos los hitos y criterios de salida (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### Añadido

- **Privacidad avanzada del puente DoH/Tor (`scripts/doh-tor-bridge.js`)**:
  eliminada la cabecera identificativa `User-Agent`, añadido *EDNS0 Padding*
  (RFC 8467 en bloques fijos de 128 bytes via `--padding-block`) para mitigar
  análisis de tamaño de paquete TLS/HTTP2, y rotación periódica de credenciales
  SOCKS5 RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`, 10 min por defecto).
- **Autenticación obligatoria en `ControlPort 9051` (`config/torrc.template`,
  `scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
  `scripts/watchdog.ps1`)**: `CookieAuthentication 1` por defecto y helper
  compartido `Get-FortressTorAuthCommand` (contraseña o cookie hexadecimal) con
  migración idempotente vía `-EnsureControl`.
- **Bloqueo anti-bypass DoQ e IPs DoH públicas (`scripts/install_fortress.ps1`,
  `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
  `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
  `scripts/linux/nftables-fortress.sh`)**: añade bloqueo saliente de
  DNS-over-QUIC (`853/UDP`) y puerto `443` TCP/UDP directo hacia resolutores DoH
  públicos conocidos tanto en Firewall de Windows como en `nftables`.
- **Cifrado DPAPI de secretos en `config/.env` (`scripts/protect-env-secrets.ps1`,
  `scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js`)**: cifra en reposo
  claves sensibles (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, tokens de alertas y
  `TOR_CONTROL_PASSWORD`) con `DPAPI:<base64>` (`LocalMachine`), descifrables al
  vuelo por PowerShell y Node.js.
- **Llamadas del Centinela AI a Gemini por Tor (`scripts/ai_dns_guard.js`)**:
  `AI_USE_TOR=1` por defecto enruta `generativelanguage.googleapis.com:443` sobre
  SOCKS5 `127.0.0.1:9050` en modo *fail-closed* (sin fuga directa a clearnet).
- **Verificación Authenticode en binarios (`scripts/integrity-check.ps1`)**:
  el manifiesto SHA-256 vigila ahora `AdGuardHome.exe`, `node.exe`,
  `unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` y `tor.exe` junto a su
  estado y huella de firma Authenticode.
- **Seguridad de cadena de suministro en GitHub (`.github/workflows/*.yml`,
  `tools/check-mermaid.js`)**: todas las GitHub Actions fijadas por commit SHA
  inmutable, atestación criptográfica SLSA Provenance en releases
  (`actions/attest-build-provenance`), análisis estático **CodeQL** para
  JavaScript y validador automático de diagramas Mermaid en CI.
- **Suite ampliada a 28 comprobaciones (`scripts/test_fortress.ps1`)**: añade
  el check 28 (`ControlPort` autenticado + reglas `DOQ_853` / `DOH_IPs`).

## [2.1.0] - 2026-12-01

### Añadido

- **Documentación bilingüe completa**: espejo en inglés (`*.en.md`) de la
  documentación con selector `[English](X.en.md) · [Español](X.md)`, manteniendo
  el español como idioma principal.
- **Puentes Tor asistidos (`scripts/tor-bridges.ps1`)**: detecta bloqueo de Tor
  leyendo `status/bootstrap-phase` por `ControlPort 9051` (migración idempotente
  con `-EnsureControl`) o fallos persistentes de salida (`firstFailureAt`), y
  aplica `snowflake` u `obfs4` tras `tor.exe --verify-config`, copia
  `.bak-bridges-*` y reversión con `-Undo`.
- **Rotación verificada de upstreams (`scripts/rotate-upstream.ps1`)**: prueba
  resolución y DNSSEC (bit `AD`) en `5336`/`5350`/`5335` (`UPSTREAM_CANDIDATES`
  en `.env`; en `privacy` restringido a `5335`). Opt-in (`UPSTREAM_ROTATION=1`),
  tarea diaria `AdGuardHome_Fortress_UpstreamRotate` (04:00, SYSTEM),
  invariantes YAML estrictos, `--check-config` y rollback automático.
- **Alertas externas opt-in (`scripts/fortress-alerts.ps1`,
  `scripts/fortress-health.ps1`)**: avisos por `ntfy` (`https://` o
  `http://127.0.0.1`/`localhost`) y Telegram (TLS 1.2+) cuando el pipeline cae,
  Tor rota circuito o el failsafe entra en emergencia. Solo envía equipo, nivel,
  código, mensaje fijo y hora UTC (nunca consultas), con rate-limit
  `ALERT_MIN_INTERVAL`.
- **Reglas anti-fuga Linux (`scripts/linux/nftables-fortress.sh`)**: tabla
  aislada `inet fortress` por UID numérico de Tor (`id -u` o `--tor-uid N`),
  `--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` y `--status`.
- **Suite ampliada a 27 comprobaciones (`scripts/test_fortress.ps1`)**: añade
  checks 24–27 (`privacy` sin terceros, alertas opt-in sin consultas, salida/puentes
  Tor y rotación sin deriva).
- **Controles preventivos en CI (`tools/check-ps-param-collisions.ps1`,
  `.github/workflows/main.yml`)**: detección AST de colisiones de parámetros
  `[switch]`, cobertura de despliegue en `$scriptsToCopy`, `bash -n`/`shellcheck`
  en scripts Linux y consistencia de versión (`package.json`/`CHANGELOG`/`README`).

### Corregido

- Integración completa de `2.1.0` sobre los parches de estabilidad de `2.0.7`
  (puente DoH/HTTP2, centinela IA, decoy, analizador, doctor, generadores YAML
  y Docker) más corrección de `Get-FortressEnvValue` en claves `.env` vacías,
  colisión `$check` en `tor-bridges.ps1` y escritura de una sola pasada en
  `rotate-upstream.ps1`.

## [2.0.7] - 2026-12-01

### Corregido

- **Multiplexación y estabilidad del puente HTTP/2 en `scripts/doh-tor-bridge.js`**:
  reutiliza sesiones `ClientHttp2Session` activas por resolutor con unión de
  handshakes concurrentes (`connectingPromise`), neutraliza rechazos tardíos en
  segundo plano tras `withCallerTimeout` para evitar caídas por
  `unhandledRejection`, normaliza el Transaction ID DNS en respuestas DoH
  cacheadas (RFC 8484), soporta pipelining TCP sin cerrar el socket ante un
  `SERVFAIL` individual y escribe `doh-bridge-status.json` con respaldo seguro
  ante bloqueos de archivo en Windows.
- **Protección de red, modelo y panel en `scripts/ai_dns_guard.js`**:
  carga `.env` antes de derivar `AGH_PORT` (`3000` por defecto), usa cabecera
  `x-goog-api-key`, aplica siempre `heuristicVerdict` ante errores o timeouts de
  red hacia Gemini (cerrando el bypass `'SAFE'`), conmuta automáticamente al
  modelo alternativo (`gemini-2.5-flash-lite` <-> `gemini-3.5-flash-lite`) si la
  API devuelve `HTTP 404`, pausa el escaneo 31 minutos ante `HTTP 401/403/429` y
  deduplica marcas temporales de `querylog` para evitar falsos positivos de C2.
- **Protección anti-cascada y bucle en `scripts/decoy_dns.js`**: limita el
  resolutor interno a `tries: 1`, mantiene el bucle activo con circuit breaker
  de 5 minutos cuando AdGuard/Tor están lentos, corrige `BASE_DIR` desplegado y
  protege la escritura atómica de `decoy-status.json` en Windows.
- **Lanzadores `.cmd` y `.vbs` (`launchers/*`)**: corrige la sobreescritura de
  `FORTRESS_DIR` en modo repositorio, normaliza finales de línea CRLF y unifica
  la delegación VBScript hacia `.cmd` con `node\node.exe` portable bajo `SYSTEM`.
- **Autocuración sin vaciados de caché ni falsos positivos en `scripts/watchdog.ps1`,
  `scripts/fortress-analyzer.ps1`, `scripts/fortress-health.ps1` y `scripts/failsafe-dns.ps1`**:
  elimina el `Clear-DnsClientCache` incondicional cada 60/120 s cuando no hubo
  reparaciones, sondea `5350` con `.onion` cuando el puente `5336` está activo
  (evitando degradaciones falsas y preservando `5336` salvo `-AllowUpstreamFallback`),
  amplía los timeouts sobre Tor a 12 s con verificación de salida en `443` si un
  nodo rechaza `80`, y espera la parada efectiva de `AdGuardHome` antes de
  escribir `AdGuardHome.yaml`.
- **Coherencia de ACLs, guardián e instalador (`protect-fortress.ps1`,
  `watchdog-guard.ps1`, `install_fortress.ps1`, `integrity-check.ps1`,
  `repair-system.ps1`, `uninstall_fortress.ps1`)**: actualiza el manifiesto
  cuando ya existe aunque se invoque `-SkipProtection` (evitando reversiones del
  guardián), mantiene lectura S4U en `data`/`logs`, crea reglas de bloqueo
  directo `443` para `AdGuardHome.exe`, retira tareas heredadas duplicadas y solo
  arranca `unbound` en el perfil `privacy`.
- **Diagnóstico sin falsos positivos (`scripts/fortress-doctor.ps1`,
  `scripts/fortress-health.ps1`)**: `Get-FortressProcessList` devuelve siempre
  un array (en PowerShell 5.1 un único proceso se desempaquetaba y `.Count`
  valía `$null`), y el doctor solo analiza los últimos 15 minutos de log
  (y desde el arranque actual del puente) en lugar de errores de días previos.
- **Despliegue que recarga el código nuevo (`install_fortress.ps1`,
  `protect-fortress.ps1`)**: detiene el puente previo antes de relanzar la tarea
  (`-MultipleInstances IgnoreNew` ignoraba el arranque), recicla watchdog,
  centinela y señuelo, y repara elementos de la raíz con ACL vacía.
- **Modelo Gemini por defecto**: `gemini-3.5-flash-lite` (con respaldo
  automático a `gemini-2.5-flash-lite` ante `HTTP 404`).
- **Perfil Docker y generadores YAML (`docker/*`, `tools/*.js`)**: añade
  `healthcheck` al sidecar `doh-bridge` antes de arrancar `adguardhome`, repara
  el particionado por secciones YAML de nivel superior en `tools/generate_config.js`
  y `tools/build_master_fortress.js` (sin claves duplicadas) e impide que
  `tools/apply_*.js` y `tools/update_adguard_settings.js` inyecten bootstraps o
  upstreams públicos fuera de Tor.

## [2.0.6] - 2026-11-30

### Eliminado

- **Canal de correo privado**: se retira `scripts/alert-email.ps1`, la
  configuración SMTP y la generación de `.eml`. El correo es un asunto separado
  del servidor DNS; el analizador deja las alertas en
  `data/analyzer-events.jsonl` y en `analyzer.log`.

### Cambiado

- **Analizador (`scripts/fortress-analyzer.ps1`)**: se elimina el parámetro
  `-NoEmail` y toda dependencia del canal de correo. Las reparaciones, el estado
  y los eventos no cambian.
- **Versión del paquete**: `2.0.6`.

## [2.0.5] - 2026-11-30

### Añadido

- **Analizador en tiempo real (`scripts/fortress-analyzer.ps1`)**: ciclo cada
  minuto con estado JSON, eventos JSONL y log rotado. Comprueba servicios,
  DNS UDP/TCP, Tor SOCKS/DNSPort, adaptadores, reglas anti-fuga, heartbeat,
  CPU, RAM, disco, IPv6 y conexiones directas de AdGuard. Repara servicios,
  DNS, firewall y upstream; reinicia AdGuard tras dos fallos con enfriamiento.
- **Correo privado (`scripts/alert-email.ps1`)**: SMTP con TLS y contraseña
  DPAPI, mensaje `.eml` local con ACL privada y configuración fuera de Git en
  `config/alert-email.json`. Sin SMTP/destinatario no se inventa una cuenta:
  el canal queda listo y el `.eml` local es la entrega disponible.
- **Documentación (`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: funcionamiento,
  estado, reparaciones, configuración SMTP, límites y modelo de privacidad.

### Cambiado

- **Puente 5336 opcional**: el watchdog, `fortress-health.ps1` y la
  comprobación 23 solo lo exigen si `AdGuardHome.yaml` lo declara como
  upstream. Con el perfil actual (`127.0.0.1:5350`) ya no se genera un fallo
  ni se bloquea la validación de AdGuard por un puente legacy roto.
- **Tarea `AdGuardHome_Fortress_Analyzer`**: registro cada minuto en S4U,
  oculta, con instancia única y límite de cinco minutos. Se elimina en el
  desinstalador.
- **Versión del paquete**: `2.0.5`.

### Corregido

- **DNS IPv4/IPv6 en todas las interfaces**: el failsafe, el instalador y
  `repair-system.ps1` fijan `127.0.0.1` en todos los adaptadores no-loopback con
  IP, incluidas Wi-Fi, virtuales y desconectados. Añaden `::1` solo si la pila
  IPv6 está habilitada; con `DisabledComponents=255` no se toca IPv6 y no hay
  fuga por ese protocolo. Se eliminan los DNS IPv6 `fec0:...` que quedaban en
  interfaces ocultas.
- **Comprobación 17 ampliada**: exige IPv4 `127.0.0.1`, IPv6 `::1`, escucha de
  AdGuard en `::1:53` y una consulta real por IPv6. Sigue siendo una suite de
  23 comprobaciones.

### Documentación

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: alcance, comandos de
  verificación, límites y reversión del cambio de DNS por interfaz.
- README y troubleshooting actualizados para Wi-Fi e IPv6.

## [2.0.4] - 2026-11-28

Verificación integral de la fortaleza en Windows 11 y corrección de los fallos
que impedían el 23/23.

### Añadido

- **Verificación documentada (`docs/VERIFICACION-2026-11-28.md`)**: línea base
  20/23, causas raíz, cambios, evidencia final 23/23 y límites conocidos.
- **Sonda DNS robusta en la suite**: los tests 4, 5, 6 y 18 usan
  `Test-FortressDnsQuery` con timeout, puerto y RCODE explícitos, en lugar de
  `Resolve-DnsName -QuickTimeout`/`nslookup -port`.
- **Reparación consolidada (`repair-system.ps1`)**: ACL, reglas inbound
  3000/9050, tareas S4U, hardening, espera activa del DNS y manifiesto.
- **Diagnóstico DHCP (`test-dhcp-mode.ps1`)**: mide DHCP con las reglas
  temporalmente desactivadas y restaura siempre `127.0.0.1`.
- **Tests endurecidos**: test 1/3 rechazan bindings fuera de loopback; test 2
  exige confirmar `IsTor`; test 14 exige un failsafe activo; test 16 avisa si
  falta el hash; test 19 avisa si watchdog/guardián están deshabilitados; test
  21 avisa si falta `integrity-check.ps1`. La suite devuelve exit 1 con
  cualquier FAILED/WARN; `repair-system.ps1` devuelve exit 1 si el DNS no queda
  listo.

### Cambiado

- **Watchdog y guardián** se registran con el usuario actual en S4U/Highest, no
  como SYSTEM, porque el `permcheck` de AdGuard elimina SYSTEM del ACL.
- **`repair-system.ps1`** solo cambia el DNS del sistema con `-SetSystemDns`;
  antes lo fijaba en `127.0.0.1` en cada ejecución.
- **Instalador** copia `fortress-health.ps1`, `fortress-doctor.ps1`,
  `dns-probe.js` y `set-adguard-upstreams.js`, y registra el watchdog con la
  cuenta actual.
- **Test 17** devuelve WARN si el DNS está en automático: es la activación
  final pendiente, no un fallo de la fortaleza.

### Corregido

- **Heartbeat viejo (test 13)**: ACL de `watchdog.heartbeat` y tarea del
  watchdog activa; heartbeat fresco en 10-22 s.
- **Acceso denegado a `fortress.manifest.json` y
  `edition-hardening.report.json` (test 21)**: ACL de lectura para Usuarios y
  manifiesto regenerado (38 ficheros).
- **NetBIOS pendiente (test 22)**: `network-hardening.state.json` con escritura
  para Administradores; `harden-network-protocols.ps1` exit 0. Requiere
  reinicio para efectividad total.

### Notas

- El DNS automático (DHCP) no resuelve mientras estén activas las reglas
  `AdGuard_Block_Outbound_DNS_UDP/TCP` (Program=Any, RemotePort=53); el estado
  funcional es `127.0.0.1` y `AdGuardHome_DNS_Failsafe` lo mantiene. No se debe
  desactivar sin un plan alternativo.
- La prueba DHCP controlada confirmó que el router `192.168.0.1` rechaza las
  consultas DNS incluso con el firewall abierto; el usuario aprobó el estado
  final `127.0.0.1`.
- **Versión del paquete**: `2.0.4`.
- Suite final: **23/23**. Publicado en la rama `main` de
  `github.com/jpscalero/adguardhome-tor-dns-fortress` con el commit de la
  versión 2.0.4. No se creó tag ni release automáticamente.

## [2.0.3] - 2026-11-26

Parche de seguridad: cierra el descubrimiento de nombres y SMBv1, las vias
clasicas de envenenamiento y relevo de credenciales en redes locales.

### Añadido

- **Endurecimiento de protocolos locales
  (`scripts/harden-network-protocols.ps1`)**: desactiva LLMNR
  (`EnableMulticast=0`), NetBIOS sobre TCP/IP en todos los adaptadores
  (`NetbiosOptions=2`), WPAD (`AutoDetect=0` y `DisableWpad=1`) y SMBv1
  (servidor y cliente `mrxsmb10`). Guarda el estado original en
  `network-hardening.state.json` y se revierte con `-Undo`; `-DryRun` muestra
  el estado sin tocar nada.
- **Instalación para principiantes (`docs/INSTALACION-FACIL.md`)**: guía paso a
  paso para quien nunca ha usado GitHub, PowerShell ni Tor, con enlaces de
  descarga, avisos de SmartScreen y solución de problemas básicos.
- **Instalador de doble clic (`INSTALAR.cmd`)**: se eleva solo, prepara el
  usuario creado en el asistente de AdGuard Home, genera `config\.env`,
  descarga Node portable si falta, aplica la configuración y arranca los
  servicios. Incluye `COMPROBAR.cmd` y `DESINSTALAR.cmd` para el día a día.
- **Comprobación 22 de la suite**: verifica LLMNR, WPAD, NetBIOS y SMBv1.
- **Puente DoH-over-Tor (`scripts/doh-tor-bridge.js`)**: escucha DNS en
  `127.0.0.1:5336` (UDP/TCP) y lo envía a Quad9 por DoH a través de
  `127.0.0.1:9050`, validando el certificado TLS y reenviando el bit DO.
  AdGuard Home ya no abre conexiones DNS directas a Internet.
- **Comprobación 23 de la suite**: verifica el puente, sus listeners y que
  AdGuard no tenga conexiones establecidas directas a 53/443/853.

### Cambiado

- **Instalador**: nuevo modificador `-SkipNetworkHardening`; el endurecimiento
  de red se aplica después de la privacidad del navegador. El perfil DNS por
  defecto pasa a `tor` y registra la tarea `AdGuardHome_Fortress_DoHBridge`
  con repetición cada 5 minutos. `-SkipUnbound` ya solo omite Unbound, no el
  perfil DNS.
- **Desinstalador**: revierte el endurecimiento de red y borra su estado con
  `-RemoveData`.
- **Suite de pruebas**: pasa de 21 a 23 comprobaciones (22 red local, 23
  puente DoH/Tor y fugas directas).
- **Versión del paquete**: `2.0.3`.

### Corregido

- **Fuga DNS por `http_proxy`**: AdGuard Home solo aplica `http_proxy` a su
  cliente HTTP. `dnsproxy` no admite `socks5://` en upstreams, así que los
  DoH salían directos a Quad9/Cloudflare. Ahora los perfiles `tor`, `speed` y
  `censorship` apuntan al puente local `127.0.0.1:5336`; el puente es el único
  que habla con `127.0.0.1:9050`. Sin fallback directo: si el puente cae, el
  DNS falla cerrado. DNSSEC se sigue validando en Quad9 y `.onion` en 5350.
- **Bug `Resolve-DnsName -Port`**: PowerShell 5.1 no tiene ese parámetro. Las
  comprobaciones de Unbound (`setup-unbound.ps1`) y de la suite ahora usan
  `nslookup -port=...`, que además distingue la respuesta real del servidor.

### Notas de migración

- La primera ejecución sobre un `AdGuardHome.yaml` anterior migra el bloque
  DNS: conserva filtros, usuarios y resto de claves, crea respaldo y valida con
  `--check-config`. Si el puente no escucha en 5336, el perfil no se aplica.
- NetBIOS y SMBv1 pueden requerir reinicio para que el cambio sea completo.
  Desactivar SMBv1 rompe equipos muy antiguos (Windows XP/2003 y algunos NAS):
  usa `harden-network-protocols.ps1 -Undo` para volver atrás.

## [2.0.2] - 2026-11-25

Cierre de la deuda operativa de la 2.0.1 y salto de la Fase 5: la fortaleza ya
no depende de un resolutor de terceros y resiste mejor la manipulacion local.

### Añadido

- **Resolutor recursivo propio (`config/unbound.conf.template`,
  `scripts/setup-unbound.ps1`)**: Unbound escucha solo en `127.0.0.1:5335`,
  resuelve desde la raiz, valida DNSSEC con ancla de confianza RFC 5011 y no
  escribe log de consultas. El instalador verifica el SHA256 del ZIP oficial y
  registra servicio o tarea; `-Undo` lo retira.
- **Perfiles DNS (`scripts/apply-dns-profile.ps1`)**: `privacy` (recursivo
  propio), `speed` (DoH en paralelo sobre Tor) y `censorship` (DoH con timeouts
  amplios para redes hostiles). Reescribe solo el bloque `FORTRESS-UPSTREAM`,
  crea respaldo, valida con `--check-config` y revierte si falla. Nuevo
  `DNS_PROFILE` en `config/.env`.
- **Capa anti-manipulacion (`scripts/protect-fortress.ps1`)**: ACL de solo
  lectura para Usuarios en scripts/lanzadores y acceso exclusivo de
  SYSTEM/Administradores a `config`, `data` y `logs`; recuperacion automatica de
  AdGuardHome, tor, GoodbyeDPI y unbound; watchdog con repeticion cada 5 minutos;
  reglas de firewall entrantes para 3000, 9050, 9051, 5350 y 5335.
- **Guardian del watchdog (`scripts/watchdog-guard.ps1`)**: cada 10 minutos
  comprueba heartbeat, recrea la tarea del watchdog si desaparece, arranca
  servicios, reactiva reglas anti-fuga y restaura scripts alterados.
- **Integridad SHA256 (`scripts/integrity-check.ps1`)**: manifiesto y copia base
  de scripts y binario; `-Create`, `-Verify` y `-Restore`. La suite falla si un
  hash cambio.
- **Privacidad del navegador (`scripts/harden-browser-privacy.ps1`)**: Firefox
  con `privacy.resistFingerprinting` (zona horaria UTC, idioma en-US),
  aislamiento de cookies y WebRTC desactivado; Chrome/Edge sin cookies de
  terceros, sin WebRTC directo y con DoH apagado. Reversible con `-Undo`.
- **Suite de 21 comprobaciones**: perfil recursivo, tareas reforzadas, ACL y
  recuperacion de servicios, integridad y reglas entrantes.
- **CI de paquete**: job que compara `git archive` con `git ls-files` para que
  nunca vuelva a publicarse un ZIP incompleto.

### Cambiado

- **Release (`release.yml`)**: `workflow_dispatch` exige un tag `vX.Y.Z`
  existente, hace checkout exacto, rechaza ramas, calcula el titulo
  `# Fortaleza DNS <tag>` y verifica el contenido del ZIP antes de publicar.
- **Instalador**: nuevos modificadores `-Profile`, `-SkipUnbound`,
  `-SkipProtection` y `-SkipBrowserPrivacy`; el watchdog se registra con
  repeticion y el guardian se anade al despliegue.
- **Desinstalador**: revierte proteccion, privacidad del navegador y Unbound, y
  elimina las reglas entrantes nuevas.
- **Version del paquete**: `2.0.2`.

### Corregido

- **Deuda de la release 2.0.1**: el release manual ya no puede empaquetar la
  rama `main` ni heredar el titulo de la version anterior; el cuerpo se genera
  desde `docs/RELEASE-NOTES.md` con el tag real.

### Notas de migracion

- Nada se elimina. El perfil por defecto sigue siendo `speed`; para pasar a
  recursivo: `scripts\setup-unbound.ps1 -PackagePath <zip>` y despues
  `scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- La release `v2.0.0` debe borrarse a mano en GitHub (`gh release delete v2.0.0`);
  requiere permisos del repositorio y no se automatiza desde el workflow.


- **Preparación de credenciales (`scripts/preparar-config-inicial.ps1`)**: toma
  el hash bcrypt que crea el asistente de AdGuard Home y lo inyecta en la
  plantilla endurecida, sin pedir al usuario que edite YAML ni genere hashes.
- **Servicios automáticos (`scripts/instalar-servicios.ps1`)**: registra y
  arranca AdGuard Home, Tor y, si está disponible, GoodbyeDPI. Si GoodbyeDPI
  falta, avisa y continúa.
- **Perfiles por edición de Windows (`scripts/windows-edition.ps1`)**: detecta
  Home, Pro, Pro for Workstations, Pro Education, Education, Enterprise, LTSC,
  IoT y Server; asigna un tier y decide qué módulos de hardening se aplican.
- **Hardening por edición (`scripts/apply-edition-hardening.ps1`)**: aplica
  registro de firewall, registro DNS Client y auditoría de Defender (ASR/NP/CFA)
  en Pro o superior; comprueba AppLocker, App Control, Credential Guard,
  BitLocker, Hyper-V/Sandbox y Application Guard sin activarlos; genera
  `edition-hardening.report.json` y guarda el estado reversible en
  `edition-hardening.state.json`. Admite `-DryRun`, `-Undo` y `-Edition`.
- **Documentación de ediciones (`docs/EDICIONES-WINDOWS.md`)**: matriz completa
  por edición, explicación de Ethernet y casos especiales (IPv6-only, portales
  cautivos, VPN, adaptadores virtuales).

### Cambiado

- **`install_fortress.ps1`**: nuevos modificadores `-EditionProfile` y
  `-SkipEditionHardening`; el instalador muestra el perfil detectado, copia los
  scripts de edición y aplica el hardening correspondiente después del DoH de
  los navegadores.
- **`install_fortress.ps1`**: nuevo modificador `-SkipDiagnostics` para que el
  instalador fácil ejecute la comprobación final después de arrancar los
  servicios, en lugar de antes.
- **Suite de diagnóstico (`scripts/test_fortress.ps1`)**: muestra el perfil de
  Windows y el resumen del hardening de edición sin alterar las comprobaciones
  existentes; añade la comprobación 17, que verifica que el DNS IPv4 real de
  Windows apunta a `127.0.0.1` en los adaptadores físicos activos.
- **Desinstalador (`scripts/uninstall_fortress.ps1`)**: revierte el hardening de
  edición con `apply-edition-hardening.ps1 -Undo` antes de eliminar datos.

### Corregido

- **Fuga de módulos al forzar un perfil de edición**: `-Edition Enterprise` en
  un equipo Pro activaba el informe Enterprise, y en Home podía activar el
  registro de firewall, el registro DNS Client y ese mismo informe, porque esos
  módulos declaraban `Available = $true` y solo miraban el tier solicitado.
  Ahora la edición real recorta siempre el perfil pedido (`Tier` nunca supera
  `DetectedTier`) y cada módulo comprueba además el tier detectado, así que un
  equipo Home no ejecuta nada de Pro, Pro nada de Education y ninguno de los
  dos el informe Enterprise. El perfil forzado por encima de la edición se
  muestra como `(forzado, limitado a …)` con un aviso visible.
- **Acentos y símbolos corruptos en la consola**: Windows PowerShell 5.1
  escribía con la página de códigos OEM y la suite mostraba `T?nel`,
  `Resoluci?n` y `???` en el encabezado. El nuevo helper
  `scripts/console-utf8.ps1` fija la salida UTF-8 del proceso y se carga desde
  todos los scripts, así que `COMPROBAR.cmd` y las ejecuciones directas ya
  muestran acentos y el escudo correctamente, sin tocar la configuración del
  sistema.
- **Comprobación de administrador en los `.cmd`**: se usa `fltmc filters` en
  lugar de `net session`, que no es fiable en Windows Home.
- **BOM UTF-8 en los scripts PowerShell**: se añadió la cabecera a los cinco
  scripts que no la tenían y el CI ahora la verifica en cada ejecución.
- **DoH de Firefox (`harden-browser-doh.ps1`)**: el `policies.json` se escribe
  sin BOM, se conserva una copia `.fortress-bak` antes de modificarlo y `-Undo`
  restaura esa copia o elimina solo `DNSOverHTTPS`, sin borrar otras políticas.
- **Servicios (`instalar-servicios.ps1`)**: AdGuard Home se instala desde su
  propia carpeta y el script ya no falla si Tor, AdGuard o GoodbyeDPI estaban
  arrancados; se puede repetir con seguridad.
- **Documentación**: la salida de ejemplo del README refleja las 16
  comprobaciones reales, la descripción de resolutores coincide con la
  plantilla y el aviso del decoy se documenta como `AVISO`, no como `FAILED`.

## [2.0.1] - 2026-11-24

### Corregido

- **Paquete de la release incompleto**: el workflow copiaba carpetas con una
  lista manual y el ZIP de la 2.0.0 salia sin `docker/` ni `.github/`
  (50 entradas de 62). Ahora se usa `git archive`, que empaqueta exactamente los
  ficheros versionados y no puede olvidarse de nada.

## [2.0.0] - 2026-11-24

Consolidación de las correcciones probadas en producción y de las mejoras de
privacidad pendientes. Nada se elimina: todo lo de 1.0.0 sigue funcionando.

### Añadido

- **Failsafe de red (`scripts/failsafe-dns.ps1`)**: comprobación cada dos minutos
  con sonda TCP al puerto 53. Restaura `127.0.0.1` y las reglas anti-fuga si
  AdGuard responde, y pasa a modo emergencia (DNS público y reglas off) si no.
  Nunca pisa un DNS ajeno a la fortaleza y soporta `-DryRun`, `-Trace` y `-Restore`.
- **Endurecimiento de secretos (`scripts/harden-env-acl.ps1`)**: quita la herencia
  de `config/.env`, deja solo SYSTEM, Administradores y el propietario, y guarda
  la ACL original para revertir con `-Restore`.
- **Node portable verificado (`scripts/bootstrap-node-portable.ps1`)**: descarga
  el ZIP oficial, comprueba SHA256 contra `SHASUMS256.txt` y lo deja en
  `<fortress>\node` sin tocar el registro (evita el error 1603 del MSI).
- **Lanzadores robustos**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
  `ocultar_guardia.vbs` y `ocultar_decoy.vbs` resuelven rutas y `node.exe`
  portable, también cuando el watchdog los ejecuta como SYSTEM.
- **DoH del navegador desactivado (`scripts/harden-browser-doh.ps1`)**: políticas
  de Chrome, Edge y Firefox para que no se salten AdGuard Home, con `-Undo`.
- **`AI_MODE` en el centinela**: `off`, `local` (Ollama), `aggregate` (hash con
  sal, por defecto) y `full`. En `aggregate` el dominio nunca sale del equipo.
- **Reglas anti-fuga ampliadas**: bloqueo saliente de 853/TCP (DoT) y 5353/UDP
  (mDNS), además de 53/UDP y 53/TCP.
- **Suite de 16 comprobaciones**: ACL del `.env`, reglas 853/mDNS, frescura del
  heartbeat, tarea del failsafe, políticas de DoH e integridad del binario.
- **Desinstalador (`scripts/uninstall_fortress.ps1`)**: deshace tareas, reglas,
  DNS, políticas y ACL, con `-DryRun` y `-RemoveData` opcional.
- **Tests unitarios sin red (`tests/*.test.js`)**: entropía, apex, beaconing,
  redacción y heurística local con `node --test`.
- **CI real**: workflow de PowerShell (sintaxis + PSScriptAnalyzer), Node
  (sintaxis + tests), invariantes de configuración, gitleaks, actionlint y
  markdownlint. Release automática por tag con `SHA256SUMS`.
- **Plantillas**: issues de bug y de mejora, plantilla de PR, `CODEOWNERS`,
  `dependabot.yml`, `NOTICE` de terceros y `docs/LIMITS.md`.
- **Perfil Docker/Linux** en `docker/` (AdGuard Home + Tor) y `docs/LINUX.md`.

### Cambiado

- **Watchdog sin bucles de relanzamiento**: comprueba credenciales y `AI_MODE`
  antes de arrancar el centinela, detecta lanzadores en vuelo y aplica un
  enfriamiento de 5 minutos. Elimina la fuga de procesos `wscript` observada en
  producción (188 procesos).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, copia
  de los scripts nuevos, registro de la tarea del failsafe y ACL del `.env` al
  final de la instalación.
- **`torrc.template`**: `IsolateSOCKSAuth` en el `SocksPort` y `ClientUseIPv6 0`
  para evitar timeouts silenciosos de circuito.
- **Suite**: de 10 a 16 comprobaciones y cabecera actualizada.

### Corregido

- **Fuga de lectura de secretos**: la ACL heredada de `config/.env` incluía un
  SID de contenedor de aplicaciones (`S-1-15-3-...`) y permitía leer la clave de
  Gemini y la contraseña del panel a aplicaciones empaquetadas.
- **Centinela sin credenciales**: ya no se relanza en bucle infinito; avisa una
  vez y espera cinco minutos.
- **`AI_MODE=aggregate` sin clave**: cae a la heurística local en lugar de
  fallar.

## [1.0.0] - 2026-09-30

### Añadido
- **Túnel Tor SOCKS5 por Upstream (`AdGuardHome.template.yaml`)**: Enrutamiento estricto de todas las peticiones DNS upstream hacia el proxy SOCKS5 local de Tor (`[https://...] socks5://127.0.0.1:9050`), garantizando que los resolutores DoH nunca observen la dirección IP de origen real.
- **Suite de Diagnóstico Ampliada a 10 Pruebas (`scripts/test_fortress.ps1`)**: Verificación automatizada de puerto 53 UDP, proxy SOCKS5 Tor (9050), DNS nativo de Tor (5350), resolución local, mapeo de IPs virtuales `.onion`, bloqueo de telemetría/DGA, driver GoodbyeDPI, centinela IA, generador decoy y estado de SharedAccess.
- **Heartbeat y Resiliencia en Watchdog (`scripts/watchdog.ps1`)**: Bucle central protegido contra excepciones no controladas con archivo `watchdog.heartbeat` para auditar ciclos perdidos y soporte de rotación de circuitos Tor (`SIGNAL NEWNYM` en puerto 9051 vía `TOR_CONTROL_PASSWORD`).
- **Verificación Inicial y Pool Mixto en Señuelos (`scripts/decoy_dns.js`)**: Comprobación inicial de conectividad contra `127.0.0.1` con retroceso exponencial (backoff) y diversificación de tráfico con un pool mixto (70% académico / 30% tráfico web popular) para mitigar el fingerprinting.
- **Políticas del Repositorio**: Adición de `SECURITY.md` con procedimiento de divulgación responsable y `CONTRIBUTING.md` con estándares de codificación UTF-8 con BOM y TypeScript/JavaScript stdlib.
- **Documentación de Reversibilidad**: Nueva sección en `docs/WINDOWS_PORT_53_FIX.md` que detalla los pasos para restaurar la configuración original de Windows y el servicio `SharedAccess`.

### Cambiado
- **Parametrización Portable (`tools/*.js` y `launchers/*.vbs`)**: Sustitución de rutas hardcodeadas `C:\AdGuardHome` por `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` y resolución dinámica de rutas mediante `FileSystemObject` en todos los lanzadores silenciosos VBScript.
- **Optimización de Tor (`config/torrc.template`)**: Ajuste de `MaxCircuitDirtiness 1800` (30 minutos para evitar churn excesivo de circuitos), habilitación de `ControlPort 127.0.0.1:9051`, instrucciones de cifrado `HashedControlPassword`, configuración de bridges anti-censura (`UseBridges`) y documentación de todas las directivas.
- **Metadatos de Paquete (`package.json`)**: Definición de `"engines": { "node": ">=18" }`, scripts de comprobación, aviso informativo en `postinstall`, enlaces a repositorio, bugs y homepage.
- **Arbitraje Seguro de Puerto 53 (`scripts/watchdog.ps1`)**: Lista blanca de procesos autorizados (`dnscache`, `svchost`, `wslhost`, `wslrelay`, `AdGuardHome`) para evitar terminaciones accidentales de servicios esenciales del sistema operativo.
- **Cliente HTTP Robusto (`scripts/ai_dns_guard.js`)**: Agentes HTTP/HTTPS dedicados (`keepAlive: false`, `maxSockets: 4`), destrucción forzosa de sockets ante abortos de conexión o timeouts, y captura de señales `SIGINT`/`SIGTERM` para apagado ordenado.

### Corregido
- **Codificación UTF-8 con BOM en Scripts PowerShell**: Conversión de `install_fortress.ps1`, `watchdog.ps1` y `test_fortress.ps1` al formato UTF-8 con BOM (`0xEF, 0xBB, 0xBF`), resolviendo el error sintáctico bloqueante en Windows PowerShell 5.1.
- **Eliminación de la Mutación Destructiva de `ServiceDll`**: Eliminada la modificación de `ServiceDll = ipnathlp.dll.disabled` en el instalador, adoptando la solución limpia basada en `IcsDnsEnabled=0` y eliminación de triggers sin degradar componentes del sistema.
- **Procesamiento de `.env`**: Mejora en el parser de expresiones regulares de variables de entorno para omitir comentarios y limpiar comillas en valores.
