# Fortaleza DNS — notas de la versión

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Este fichero alimenta el cuerpo de la release (`body_path` en
> `.github/workflows/release.yml`). Se mantiene **sin número de versión**: el
> workflow calcula `# Fortaleza DNS <tag>` y lo antepone, así que una release
> nueva nunca hereda el número de la anterior.

Base `2.2.2` → `2.3.0` evolucionada en **`3.0.0`** hacia una plataforma unificada de **Privacidad DNS, Evasión Anti-Censura, IA/XDR 100 % Local y NIDS Perimetral**: `INSTALAR-TODO.cmd` descarga AdGuard Home, Tor y GoodbyeDPI con SHA-256 + Authenticode, configura el panel por API sin exponer contraseñas en CLI e integra Snort IDS (76 reglas) y Fortress XDR Local v4.5.2.

## 3.0.0 — Fortaleza DNS + Fortress XDR Local v4.5.2 + Snort 76 reglas + CI CodeQL v4

- **Fortress XDR Local v4.5.2 (`fortress-xdr/`):** motor XDR loopback (`127.0.0.1:18443`, Bearer 256-bit) con 4 modelos ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`), verificación SHA-256 fail-closed, 400 reglas Sigma, YARA lazy (TTL 120 s), lector **Sysmon nativo `wevtapi.dll`**, **JA4 en streaming (`tshark`)**, detector **DNS Bypass** (Sysmon 3 vs 22 + caché `Dnscache`), **Memscan RWX** HVCI, **Grafo Temporal** anti-FP y **LLM 8B bajo demanda** (`Foundation-Sec-8B` + Abogado del Diablo) con limpieza de huérfanos y **0 MiB VRAM en reposo**.
- **AI DNS Sentinel (`scripts/ai_dns_*.js`):** 18 señales locales (`ai_dns_features.js`), baseline (`ai_dns_baseline.js`), allowlist (`ai_dns_feedback.js`), triage (`ai-fortress-triage.ps1`) y puente hacia Fortress XDR con privacidad HMAC por defecto.
- **Snort IDS ampliado a 76 reglas (`SID 1000001`–`1000133`):** +20 reglas ASCII validadas con `snort -T` (DoH bypass TCP/UDP/SNI, DNS tunneling, fuga `.onion`, C2 Cobalt Strike/Sliver/IRC, movimiento lateral WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI y ráfagas NTP) con filtros `event_filter` en `threshold.append`.
- **Hardening ACL y resiliencia:** purga de SIDs explícitos residuales (`S-1-5-21-...`) en `Grant-Acl` y `Set-FortressPathAcl`, Watchdog v3.1 escalonado y rotación reactiva en `doh-tor-bridge.js`.
- **Calidad, CI y documentación:** **174 tests** (`140` guard + `11` IA + `3` admin + `20` XDR pytest), CI 7/7 en Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, documentación renovada en 12 idiomas, Wiki v3.0.0 completa y **28 RFC Issues (`#6`–`#33`)** en 5 Milestones (`v3.1` → `v5.0`).

## 2.3.0 — auditoría integral 3–4k: release consolidada

- **Resumen**: la release 2.3.0 reúne las fases 3, 4 y 4b–4k de la auditoría integral (más de 12 commits) y publica los arreglos F-01..F-31: privacidad fail-closed, permisos por ámbitos, concurrencia con cerrojos globales, Snort endurecido, DoH IPv6 en nftables, despliegue verificado y documentación en 12 idiomas.
- **Bugs corregidos (agrupados)**: seguridad y privacidad (sin fallback silencioso, validación HTTP 2xx, saneo y aislamiento SOCKS); failsafe y cerrojos (fail-closed, mutex globales, watchdog y analizador separados); ACL y despliegue (ACL estricta, `$LASTEXITCODE`, `verify_snort.ps1` y `uninstall_fortress.ps1` copiados por `install_fortress.ps1` y `setup-snort.ps1`); Snort (threshold, mutex, reglas afinadas y falso `2147946720` ignorado solo con el watcher en marcha); calidad (CI, PSSA con 0 bloqueantes, i18n anti-stub y validadores).
- **Cambios de comportamiento**: failsafe fail-closed por defecto (`FAILSAFE_ALLOW_FAILOPEN=1` para emergencia); ACL de `C:\Snort` por ámbitos; cerrojos `Global\` sin `Users`; `nftables-fortress.sh` bloquea DoH IPv6 en 443 TCP/UDP; el despliegue siembra `verify_snort.ps1` y `uninstall_fortress.ps1`; PSScriptAnalyzer sin bloqueantes.
- **Notas de actualización**: el host mantiene la versión 2.2.10 de `integrity-check.ps1` y de los scripts desplegados; el próximo deploy sincroniza la 2.3.0 y regenera el manifiesto. Archivos nuevos: `config/public_suffix_list.dat` y `verify_snort.ps1` desplegado. Quedan diferidos F-25 (digests Docker), F-26 (riesgos inherentes), F-36 (limpieza) y 4k-mini-3 (4 observaciones menores).

## 2.2.10 — cierre de auditoría: contraseña del panel, ACL temporal y traducciones completas

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` ya escribe la contraseña real (`$panelSecret`), limpia el secreto en memoria y solo escribe tras un `icacls` verificado; si la ACL falla, borra el fichero y aborta.
- **`snort-notify.ps1`**: ACL del `.curlcfg` con SIDs reales (`S-1-5-32-544` en lugar del inexistente `S-1-5-32-519`), creado vacío, blindado y verificado con `$LASTEXITCODE` antes de escribir credenciales; `notify.env` igual.
- **`lint:ps`**: excluye `.git`, `node_modules` y `dist`; CI alinea parseo, BOM y PSSA con el mismo filtro.
- **`test_fortress.ps1`**: pausa final en ejecuciones interactivas y parámetro `-Pause`.
- **i18n real**: `check-i18n.py` bloquea resúmenes y exige paridad de secciones, longitud y versión; 12 familias traducidas íntegramente en 12 idiomas y Wiki completa en 12 idiomas.
- **Operación**: hashes SHA-256 100 % idénticos entre repo y `C:\Snort` (EOL CRLF fijado en `.gitattributes`); `VER_SNORT.exe` retirado de `C:\Snort` y documentado; `AdGuardHome.exe` v1.0.2 firmado y pin del instalador/Docker alineado a v1.0.2; manifiesto regenerado.

## 2.2.9 — auditoría completa: privacidad fail-closed, instalador verificado y 12 idiomas

- **Snort notify fail-closed**: con Tor activo no hay fallback silencioso a `https-direct`; solo con `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. Reintento con `--max-time 8`, credencial SOCKS rotativa, cooldown de 60 s y `[WARN]` siempre trazado.
- **Instalador verificado**: SHA-256 fijado para AdGuard Home v1.0.2, Tor 16.0.4 y GoodbyeDPI 0.2.2; Authenticode obligatorio del firmante de `AdGuardHome.exe`; fallo fatal con código 1.
- **Secretos fuera de la CLI**: contraseñas por fichero efímero con ACL exclusiva y destruido en `finally`; ACL restrictiva inmediata en `PANEL-CREDENCIALES.txt` y `.env`.
- **Failsafe tolerante**: sonda UDP DNS real con 6,5 s de timeout, reintentos y verificación de servicio/SOCKS antes de abrir reglas anti-fuga.
- **Snort unificado**: 55 reglas afinadas, rotación de logs NSSM y `snort-notify.log`, mutex watchdog/`Snort_Health`, `verify_snort.ps1` y `snort-manager.ps1` alineados con `snort-fortress` v1.1.0.
- **Calidad**: CI con BOM universal, PSSA bloqueante, verificación de versión, enlaces e i18n; 21 familias documentales en 12 idiomas y Wiki actualizada.

## 2.2.8 — `test_fortress.ps1` se eleva solo y deja de dar fallos falsos

- **Autoelevación del test (`scripts/test_fortress.ps1`)**: si se ejecuta sin permisos de Administrador, comprueba el rol (`WindowsPrincipal.IsInRole`) y se relanza en una ventana elevada con UAC (`Start-Process -Verb RunAs`, `-NoExit` para conservar la salida); si se cancela el UAC, indica usar `COMPROBAR.cmd` o PowerShell como Administrador. Antes, la ACL de `C:\AdGuardHome` provocaba «Acceso denegado» y fallos falsos en los checks 14, 16, 20, 21 y 23 (21/28) aunque el equipo estuviera bien.
- **Check 16 más seguro**: usa `$env:FORTRESS_DIR` (por defecto `C:\AdGuardHome`) y `Test-Path -LiteralPath ... -ErrorAction SilentlyContinue` para no abortar por permisos.
- **Auditoría y changelog**: hallazgo H8 en `AUDITORIA.md`/`AUDITORIA.en.md` y corrección documentada en `CHANGELOG.md`/`CHANGELOG.en.md`.
- **Verificado**: `test_fortress.ps1` **28/28** en elevado, `integrity-check.ps1 -Verify` **49 ficheros sin cambios** y manifiesto y copia base regenerados con `integrity-check.ps1 -Create`; CI y CodeQL en verde.

## 2.2.7 — Snort más fuerte y gestor completo

- **55 reglas locales (`config/local.rules`, `extras/snort/local.rules`)**: 23 reglas nuevas (`SID 1000090`–`1000112`) para fuerza bruta SSH/RDP, escaneos y flood ICMP, acceso remoto desde fuera de la LAN, Telnet/FTP/SMB/RDP/VNC/SSDP hacia Internet, puertos de backdoor/C2 (`1337, 4444, 4445, 6667, 31337`), exfiltración ICMP grande, user-agents (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) y descargas `.exe`/`.ps1`/`.bat` por HTTP.
- **Menos falsos positivos**: `HOME_NET` incluye el multicast local `224.0.0.0/4` y el SSDP/UPnP de la LAN (`239.255.255.250:1900`) deja de marcar `1000100`. Filtros `event_filter` nuevos para todos los SID.
- **Gestor de Snort (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: menú de 12 opciones (estado, alertas, reglas y búsqueda por SID, configuración, verificación, servicio, rotación, notificaciones ntfy, integridad, informe completo, tareas y ayuda detallada) y modo directo `-Opcion N`.

## 2.2.6 — Verificación de Snort alineada con las reglas rev 3

- **`verify_snort.ps1`**: prueba RDP hacia `$LOCAL_IP:3389` en Loopback (`SID 1000040`), envía `Host: wpad` para el `SID 1000071` y comprueba el `SID 1000072` (`/wpad.dat` en `http_uri`).
- **Reglas unificadas (`config/local.rules`, `extras/snort/local.rules`)**: 32 reglas rev 3 en ASCII, con `$GATEWAY_IP` en lugar de la IP fija del router.

## 2.2.5 — DNS sin cortes cuando falla Tor

- **Failsafe con sonda DNS real (`scripts/failsafe-dns.ps1`)**: comprueba que AdGuard Home no solo abre el puerto 53, sino que resuelve nombres reales (consulta UDP 53 a `127.0.0.1`). Si responde pero no resuelve (puente DoH/Tor caído), activa el modo emergencia con DNS público (`1.1.1.1`/`1.0.0.1`) y reglas anti-fuga desactivadas; al recuperarse, vuelve solo a `127.0.0.1` y reactiva las reglas.
- **Watchdog reinicia Tor si su salida falla (`scripts/watchdog.ps1`)**: tras 2 auditorías seguidas con la salida de Tor caída (aunque el puerto 9050 siga abierto), reinicia el servicio `tor` con una espera de 5 minutos entre reinicios.

## 2.2.4 — Instalación en un paso para principiantes

- **Un solo doble clic (`INSTALAR-TODO.cmd`, `scripts/instalar-todo.ps1`)**: un lanzador con UAC ejecuta 8 pasos, descarga AdGuard Home, Tor Expert Bundle y GoodbyeDPI desde sus páginas oficiales, aplica la fortaleza, instala los servicios y comprueba el resultado. Snort es opcional y se pregunta al final; si falta, muestra la guía y no falla.
- **Componentes y credenciales automáticos (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: descarga y extracción idempotente de los componentes (`-SoloLista`, `-Force`) y creación del usuario y la contraseña del panel por `/control/install/configure`, sin navegador.
- **Contraseña fuera de los registros**: `instalar-todo.log` ya no contiene la contraseña del panel; solo queda en `C:\AdGuardHome\PANEL-CREDENCIALES.txt` y en `config\.env`.
- **`LEEME-PRIMERO.txt`** con los 4 pasos de instalación y `scripts/instalar-snort-opcional.ps1` con `extras/snort/`.

## 2.2.3 — Snort 2.9.x Win64 IDS nativo en Windows 11

- **Despliegue y reglas parametrizadas (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: detección pasiva en la NIC física vía Npcap coexistiendo con `WinDivert` (GoodbyeDPI), con 27 reglas (`SID 1000001`–`1000081`) para dominios monitorizados, ICMP, Nmap (SYN/FIN/XMAS/NULL/Payload), SSH/RDP, fugas DNS/DoT, mDNS/LLMNR/NBT-NS y WPAD.
- **Persistencia, notificaciones y operación (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: servicio NSSM `SnortIDS`, avisos `ntfy` cifrados con DPAPI vía Tor SOCKS5 con *rate-limit* y sanitización de IPs, rotación de `alert.ids`, suite en 1 clic y reversión completa.

## 2.2.2 — AdGuard Home v1.0.0 verificado y tarea Failsafe sin falso aviso

- **Bootstrap oficial de AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: descarga o actualiza automáticamente `AdGuardHome.exe` a `v1.0.0` verificando su SHA-256 oficial (con rollback y `--check-config` sin tocar `AdGuardHome.yaml` ni `.env`) y actualiza la imagen Docker a `adguard/adguardhome:v1.0.0`.
- **Corrección del check 14 (`AdGuardHome_Fortress_Failsafe`)**: añade disparador `-AtStartup` + `-RepetitionDuration`, dispara la primera ejecución durante la instalación y maneja `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) en `scripts/test_fortress.ps1` para lograr `28/28` en la primera instalación.

## 2.2.1 — Corrección integral de bugs detectados y Roadmap 5.0.0

- **Perfil `privacy` operativo sin conflicto de firewall**: ajuste automático por perfil en Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) y soporte `--unbound-uid` en Linux (`nftables-fortress.sh`).
- **Blindaje AdGuard / Unbound / Tor / Brave**: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, reglas `private-address:` anti-rebinding + `deny-any: yes` en Unbound, `NumEntryGuards 1` + `MaxCircuitDirtiness 600` en Tor, y políticas anti-DoH/WebRTC para **Brave** junto a Chrome/Edge/Firefox.
- **Centinela AI y Señuelo**: `data/checked_domains.json` guarda hashes HMAC con TTL 24 h (sin dominios en claro), cuarentena temporal (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), nuevo `scripts/audit-filter-lists.ps1` y `decoy_dns.js` con `crypto.randomInt`.
- **Lanzadores y Docker**: eliminada la búsqueda ciega en `PATH` de los lanzadores `.cmd`/`.vbs`; contenedores con `USER tor`, `cap_drop: ALL`, `read_only`, `no-new-privileges` y `adguard/adguardhome:v0.107.80`.
- **Documentación y Roadmap**: `SECURITY.md` unificado en español, `.gitattributes`, Wiki de GitHub saneada sin `ipnathlp.dll.disabled`, y nuevo [ROADMAP-5.0.0.md](ROADMAP-5.0.0.md) en sustitución de los roadmaps antiguos.

## 2.2.0 — Blindaje criptográfico, privacidad DoH/Tor y cadena de suministro

- **Puente DoH/Tor (`scripts/doh-tor-bridge.js`)**: sin cabecera `User-Agent`,
  *EDNS0 Padding* en bloques de 128 bytes (`--padding-block`, RFC 8467) y
  rotación periódica RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- **`ControlPort 9051` protegido (`config/torrc.template`, `tor-bridges.ps1`,
  `watchdog.ps1`)**: `CookieAuthentication 1` por defecto con soporte
  automático de cookie/contraseña mediante `Get-FortressTorAuthCommand`.
- **Bloqueo anti-bypass DoQ / IPs DoH (`install_fortress.ps1`,
  `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`,
  `uninstall_fortress.ps1`, `nftables-fortress.sh`)**: cierra `853/UDP` y
  `443` TCP/UDP directo hacia resolutores DoH públicos conocidos.
- **Secretos `.env` con DPAPI (`scripts/protect-env-secrets.ps1`) y Gemini vía
  Tor (`scripts/ai_dns_guard.js`)**: protección en reposo con `DPAPI:<base64>`
  (`LocalMachine`) y `AI_USE_TOR=1` *fail-closed* para llamadas a Gemini API.
- **Integridad Authenticode (`scripts/integrity-check.ps1`) y supply chain CI**:
  manifiesto SHA-256 ampliado a binarios críticos con comprobación
  Authenticode, GitHub Actions fijadas por SHA inmutable, análisis **CodeQL**,
  atestación **SLSA Provenance** en releases y validador Mermaid en CI.
- **Suite de 28 comprobaciones**: añade check 28 (`ControlPort` autenticado y
  reglas `DOQ_853` / `DOH_IPs`).

## 2.1.0 — Endurecimiento de red y Tor

- **Puentes Tor asistidos (`scripts/tor-bridges.ps1`)**: lectura de bootstrap
  por `ControlPort 9051` (`-EnsureControl`) y persistencia `firstFailureAt`;
  aplica `snowflake` u `obfs4` validando antes con `tor.exe --verify-config` y
  con reversión `-Undo`.
- **Rotación verificada de upstreams (`scripts/rotate-upstream.ps1`)**: opt-in
  (`UPSTREAM_ROTATION=1`, tarea diaria `AdGuardHome_Fortress_UpstreamRotate` a
  las 04:00), sondeo DNSSEC (`AD`), invariantes YAML estrictos, `--check-config`
  y rollback automático ante fallo en el puerto 53.
- **Alertas externas opt-in (`scripts/fortress-alerts.ps1`)**: `ntfy`
  (`https://` o loopback) y Telegram (TLS 1.2+), solo equipo/nivel/código/hora
  UTC, sin datos de consultas y con enfriamiento `ALERT_MIN_INTERVAL`.
- **Anti-fuga Linux (`scripts/linux/nftables-fortress.sh`)**: tabla `inet
  fortress` por UID numérico de Tor (`--tor-uid N`), `--dry-run` y `--check`.
- **Suite de 27 comprobaciones**: añade checks 24–27 (`privacy`, alertas opt-in,
  puentes/salida Tor y rotación sin deriva).

## Parche 2.0.6 — el correo sale del servidor DNS

- **Canal de correo retirado:** se eliminan `alert-email.ps1`, la configuración
  SMTP y los mensajes `.eml`. El correo es un asunto separado; el analizador
  registra sus alertas en `data/analyzer-events.jsonl` y `analyzer.log`.
- **Analizador:** desaparece `-NoEmail`; las comprobaciones, reparaciones y el
  estado JSON siguen igual.
- **Suite:** sigue siendo de 23 comprobaciones.

## Parche 2.0.5 — analizador y correo privado

- **Analizador en tiempo real:** tarea `AdGuardHome_Fortress_Analyzer` cada
  minuto; estado `data/analyzer-state.json`, eventos `data/analyzer-events.jsonl`
  y log `analyzer.log`. Repara servicios, DNS, firewall y upstream; reinicia
  AdGuard tras dos fallos y deja rastro de cada reparación.
- **Puente 5336 opcional:** solo se exige si el YAML lo declara. El perfil
  actual usa Tor DNSPort `127.0.0.1:5350`; un puente legacy roto ya no bloquea
  el watchdog ni la comprobación 23.
- **Correo privado:** SMTP TLS con contraseña DPAPI y `.eml` local con ACL
  privada. `config/alert-email.json` está fuera de Git; sin servidor SMTP,
  remitente y destinatario no hay entrega externa, solo el mensaje local. No se
  incluye ninguna credencial ni cuenta en el paquete.
- **Suite:** sigue siendo de 23 comprobaciones; la 23 acepta 5350 o el puente
  según el upstream configurado.

## Parche 2.0.4 — verificación y cierre

La suite completa volvió a **23/23** en Windows 11. Se corrigieron el heartbeat
y ACL del watchdog, el acceso al manifiesto, el NetBIOS pendiente y los tests
que podían dar falsos positivos. Toda la evidencia está en
[`docs/VERIFICACION-2026-11-28.md`](VERIFICACION-2026-11-28.md).

- **DNS final:** `127.0.0.1`. Se probó DHCP con las reglas anti-fuga abiertas y
  el router `192.168.0.1` rechazó las consultas; el failsafe mantiene `127.0.0.1`
  para no romper Internet.
- **Scripts:** los parches de un solo uso se consolidaron en
  `repair-system.ps1`; `test-dhcp-mode.ps1` queda como diagnóstico con
  restauración automática.
- **Tests:** la suite devuelve exit 1 con cualquier fallo o aviso; se
  endurecieron los checks de binds externos, salida Tor, failsafe activo,
  hash y manifiesto.

## Lo más importante

- **Resolutor recursivo propio (Unbound)**: perfil `privacy` que resuelve desde
  la raíz con DNSSEC local, sin Quad9 ni Cloudflare. Ningún tercero ve el patrón
  de consultas. Requiere descargar el ZIP oficial de Unbound y verificar su
  SHA256; el instalador no descarga binarios a ciegas.
- **Puente DoH/Tor**: AdGuard Home habla con `127.0.0.1:5336`; el puente
  (`doh-tor-bridge.js`) sale por `127.0.0.1:9050` hacia Quad9 DoH. Corrige la
  fuga que producía `http_proxy`, que no cubre el DNS de dnsproxy. Sin
  fallback directo; si el puente cae, el DNS falla cerrado.
- **Perfiles DNS conmutables**: `tor` (por defecto), `speed`, `censorship` y
  `privacy`. El bloque `FORTRESS-UPSTREAM` se reescribe con respaldo,
  validación `--check-config` y rollback automático. Los YAML antiguos sin
  marcadores se migran conservando filtros, usuarios y resto de claves.
- **Capa anti-manipulación**: ACL de solo lectura, recuperación automática de
  servicios, watchdog con repetición cada 5 minutos, guardián cada 10 minutos,
  reglas entrantes para panel/SOCKS/control/DNSPort/Unbound y manifiesto SHA256
  con restauración de scripts.
- **Privacidad del navegador**: Firefox con fingerprint uniforme (zona horaria
  UTC, idioma en-US), cookies aisladas y WebRTC desactivado; Chrome/Edge sin
  cookies de terceros ni WebRTC directo. Reversible.
- **Protocolos locales endurecidos**: LLMNR, NetBIOS sobre TCP/IP, WPAD y
  SMBv1 (servidor y cliente) desactivados, con estado reversible y `-Undo`.
  Cierra el envenenamiento de nombres y el relevo NTLM en la LAN.
- **Release 2.0.2 fiable**: `workflow_dispatch` exige tag existente, hace
  checkout exacto, rechaza ramas, calcula el título y verifica que el ZIP
  contiene todos los ficheros versionados. Un job de CI repite esa comparación
  en cada push.
- **Suite de 23 comprobaciones**: incluye el puente y la ausencia de
  conexiones DNS directas de AdGuard.

## Instalación

```powershell
# Desde una PowerShell de administrador
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Perfil recursivo (opcional, recomendado si tu prioridad es privacidad):

```powershell
# 1. Descarga el ZIP oficial de Unbound para Windows y calcula su hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Despliega el resolutor (solo loopback, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Activa el perfil y reinicia AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

Para volver al perfil DoH por Tor: `apply-dns-profile.ps1 -Profile tor -Restart`.

## Actualización desde 2.0.1 / 2.0.2 / 2.0.3

1. Copia `config/.env` (no lo pierdas).
2. Ejecuta el instalador; conserva `AdGuardHome.yaml` existente salvo `-Force`.
3. Añade `DNS_PROFILE=tor` a tu `.env` (o deja que lo escriba el perfil). El
   instalador migra el bloque DNS y registra el puente automáticamente.
4. Ejecuta `scripts\protect-fortress.ps1` para aplicar ACL, guardián y
   manifiesto de integridad.
5. Reinicia y comprueba con la suite de 23 puntos.
6. Si actualizas desde 2.0.2 o 2.0.3, ejecuta
   `scripts\harden-network-protocols.ps1` y `scripts\repair-system.ps1`
   (el instalador ya copia y aplica el hardening).
7. Reinicia para completar NetBIOS/SMBv1; vuelve a ejecutar la suite y exige
   exit 0 con 23/23.

## Verificación del paquete

El ZIP se genera con `git archive` y el workflow lo compara con
`git ls-tree -r --name-only <tag>`: si falta o sobra un fichero, la release
falla. Comprueba su integridad:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## Historial de empaquetado

- **2.0.6** — retirada del correo privado del proyecto DNS; analizador y suite
  23/23 sin cambios funcionales.
- **2.0.5** — analizador en tiempo real, correo privado SMTP/DPAPI con `.eml`
  local, puente 5336 opcional y comprobación 23 adaptada al upstream 5350.
- **2.0.4** — verificación integral 23/23, ACL/heartbeat, manifiesto, NetBIOS y
  tests estrictos; reparación consolidada. DNS final `127.0.0.1` aprobado tras
  comprobar que el router rechaza DHCP-DNS.
- **2.0.3** — parche de seguridad de protocolos locales (LLMNR, NetBIOS, WPAD
  y SMBv1) y puente DoH/Tor para cerrar la fuga DNS de dnsproxy, con
  comprobaciones 22 y 23 de la suite.
- **2.0.2** — release manual validada por tag, cuerpo calculado, ZIP comparado
  con el árbol versionado y deuda de la 2.0.1 cerrada (salvo borrar `v2.0.0`,
  que exige permisos del repositorio).
- **2.0.1** — el ZIP de la 2.0.0 salía incompleto (50 de 62 ficheros) porque el
  workflow copiaba carpetas con una lista manual. Ahora usa `git archive`.
- **2.0.0** — primera release con failsafe, `AI_MODE` y perfil Docker.
