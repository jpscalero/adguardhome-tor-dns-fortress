# Prompt de corrección — Fortaleza DNS 2.1.0 (para Antigravity)

> Documento de trabajo interno para el agente. No forma parte de la documentación
> bilingüe del proyecto; no requiere espejo `.en.md`.
>
> Lee este archivo completo antes de tocar nada y ejecuta el plan en el orden
> indicado. No publiques releases, no hagas commit ni push y no modifiques la
> release 2.0.5 salvo petición expresa del usuario.

## 1. Contexto y objetivo

Actúa como ingeniero senior de PowerShell/Windows y seguridad defensiva. Trabaja
en `adguardhome-tor-dns-fortress` (Windows 11, PowerShell 5.1, rama `main`, árbol
sin commitear). La versión **2.1.0 — Endurecimiento de red y Tor** está
implementada a medias: los scripts existen, pero tienen defectos bloqueantes, no
están desplegados en el servidor real y la documentación/versión está
desincronizada.

Objetivo: dejar la 2.1.0 completa, probada, desplegada en `C:\AdGuardHome` y sin
errores conocidos, manteniendo intactos el DNS, Tor, el puente 5336 y el trabajo
bilingüe ya realizado.

### Estado verificado el 2026-12-01 (línea base, no rehacer)

- `scripts/test_fortress.ps1` del repo: **27/27, exit 0**.
- `markdownlint-cli2 "**/*.md"`: **43 archivos, 0 incidencias**.
- `node --test tests/`: **12/12**; `node --check` de todos los `.js`: OK.
- `python tools/validate_fortress_config.py`: OK.
- Sintaxis PowerShell de todos los `.ps1`: OK; BOM UTF-8: OK.
- `tor.exe --verify-config -f C:\Tor\torrc`: válido (exit 0).
- Alerta ntfy contra un listener local: `Sent=true`, POST recibido, sin datos de
  consultas.
- La copia instalada en `C:\AdGuardHome` sigue con **23 comprobaciones** y **no
  tiene** `tor-bridges.ps1`, `rotate-upstream.ps1`, `fortress-alerts.ps1` ni la
  tarea `AdGuardHome_Fortress_UpstreamRotate`.
- `package.json` ya dice `2.1.0`, pero README/CHANGELOG/roadmaps siguen en
  `2.0.6` y “23/23”.
- PSScriptAnalyzer no está instalado en local (la CI lo instala); Telegram no se
  ha probado; `PROFILE=privacy` no se puede probar en vivo porque Unbound no está
  instalado.

## 2. Invariantes que NO puedes romper

1. El español es el idioma principal; todo documento del proyecto que crees o
   modifiques debe tener su espejo `.en.md` y el selector
   `[English](X.en.md) · [Español](X.md)`. No borres la documentación bilingüe ya
   creada (21 pares, 43 `.md`).
2. No guardes contraseñas, tokens, URLs privadas ni secretos en Git, logs,
   capturas ni mensajes. `config/.env` mantiene su ACL (SYSTEM + Administradores
   + propietario).
3. No rompas DNS, Tor, el puente 5336 ni la navegación. No cambies el upstream
   activo del equipo durante las pruebas: usa copias temporales de
   `AdGuardHome.yaml` y un `TargetDir` temporal.
4. PowerShell 5.1: código ASCII puro, BOM UTF-8 y CRLF en `scripts/*.ps1`; sin
   módulos externos en tiempo de ejecución.
5. No implementes funcionalidad de 2.2.0/2.3.0 (panel, Prometheus, Pester
   completo, etc.).
6. Si algo falla, corrige la causa; no silencies con
   `-ErrorAction SilentlyContinue`, no debilites aserciones y no marques como OK
   lo que no hayas probado.

## 3. Defectos P0 (bloqueantes; corrígelos primero)

### P0-1 — `tor-bridges.ps1`: colisión `$check` con `[switch]$Check`

**Archivo:** `scripts/tor-bridges.ps1`, funciones/líneas aprox. 255 y 331
(`$check = Test-TorConfig ...`).

**Causa:** los parámetros son variables tipadas y PowerShell no distingue
mayúsculas: `[switch]$Check` crea `$Check` como `SwitchParameter`; asignarle el
`PSCustomObject` que devuelve `Test-TorConfig` intenta convertirlo a switch y
lanza:

```text
No se puede convertir el valor "System.Management.Automation.PSCustomObject"
al tipo "System.Management.Automation.SwitchParameter".
```

**Reproducción (falla hoy):**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Force -DryRun
```

Ambas terminan con ese error y exit 1.

**Corrección:** renombra la variable local a `$configCheck` en las dos ramas y en
sus usos (`$configCheck.Ok`, `$configCheck.Text`). Revisa que ningún otro script
nuevo asigne a una variable cuyo nombre coincida (case-insensitive) con un
parámetro `[switch]` del propio script.

**Aceptación:** `-VerifyConfig` imprime “torrc válido” y exit 0; `-Apply snowflake
-Force -DryRun` valida con Tor y muestra el bloque, exit 0.

### P0-2 — `rotate-upstream.ps1`: `Set-DnsListKey` duplica la sección `dns:`

**Archivo:** `scripts/rotate-upstream.ps1`, función `Set-DnsListKey`.

**Causa:** primero precarga `$lines[0..$dnsEnd-1]` en `$out` y después el bucle
de reescritura vuelve a añadir las mismas líneas del bloque `dns:`. Cada llamada
duplica la sección; al llamarse dos veces (upstream + bootstrap) el YAML
resultante contiene **tres** bloques `dns:`/`upstream_dns:`.

**Evidencia actual:** `rotate-upstream.ps1 -DryRun -Rotate -Force` imprime 234
líneas con `upstream_dns` repetido en 5350, 5336 y 5350. Si se ejecutara sin
`-DryRun`, escribiría un YAML corrupto (el `--check-config` probablemente lo
rechazaría y haría rollback, pero es inaceptable).

**Corrección:** reescribe la función en **una sola pasada**: recorre las líneas
una vez y, al encontrar `^  upstream_dns:` o `^  bootstrap_dns:`, escribe la
clave y los valores nuevos, salta las líneas de lista antiguas
(`^\s{4,}-\s`) y continúa. No precargues el bloque para luego volver a
recorrerlo.

**Invariantes obligatorios antes de escribir** (añádelos al script y falla
cerrado si no se cumplen):

- exactamente 1 línea `^dns:$`;
- exactamente 1 `^  upstream_dns:$` y 1 `^  bootstrap_dns:$`;
- el YAML parsea con `AdGuardHome.exe --check-config`;
- el número de líneas no crece más de lo esperado (sin secciones repetidas).

**Aceptación:** en una copia temporal del YAML, `-Rotate` deja
`dns.upstream_dns` con exactamente 2 entradas (candidato y
`[/onion/]127.0.0.1:5350`), un solo bloque `dns:`, y `--check-config` exit 0. Si
el candidato es inválido (`127.0.0.1:59999`), exit 2 y el hash del YAML no cambia.

### P0-3 — `rotate-upstream.ps1`: `-DryRun` vuelca el archivo entero

**Archivo:** `scripts/rotate-upstream.ps1`, bloque `if ($DryRun)`.

**Causa:** consecuencia de P0-2; además el diff debe compararse con
`[regex]::Split($texto, '\r?\n')`, no con un patrón mal escapado.

**Corrección:** tras arreglar P0-2, muestra solo las líneas cambiadas
(`Compare-Object` con `-ReferenceObject`/`-DifferenceObject`), con prefijo
`-`/`+`, y limita la salida a 40 líneas. Si hay más, indica “… N líneas más”.
Nunca imprimas el documento completo.

**Aceptación:** `-DryRun -Rotate -Force` muestra como máximo las 2–4 líneas que
cambian y exit 0.

### P0-4 — La 2.1.0 no está desplegada en el servidor

`C:\AdGuardHome` no tiene los scripts nuevos ni la tarea de rotación; su
`test_fortress.ps1` sigue con 23 comprobaciones. Al terminar los arreglos:

1. Copia a `C:\AdGuardHome` (sin sobrescribir `AdGuardHome.yaml`):
   `fortress-health.ps1`, `fortress-alerts.ps1`, `tor-bridges.ps1`,
   `rotate-upstream.ps1`, `failsafe-dns.ps1`, `watchdog.ps1`,
   `test_fortress.ps1`, `install_fortress.ps1`, `uninstall_fortress.ps1`.
2. Registra `AdGuardHome_Fortress_UpstreamRotate` (diaria 04:00, SYSTEM,
   `-Rotate -Restart`, `MultipleInstances IgnoreNew`), de forma idempotente.
3. Reinicia la tarea `AdGuardHome_Fortress_Watchdog` para que cargue el código
   nuevo (no mates procesos por nombre; usa `Stop-ScheduledTask` /
   `Start-ScheduledTask`).
4. Verifica con la copia instalada: `C:\AdGuardHome\test_fortress.ps1` →
   **27/27, exit 0**.
5. No cambies el upstream activo (hoy `127.0.0.1:5336`) durante el despliegue.

## 4. Defectos P1 (funcionales e integración)

### P1-1 — `tor-bridges.ps1`: ControlPort ausente y detección incompleta

El `C:\Tor\torrc` real solo tiene `SocksPort` y `DNSPort`; no tiene
`ControlPort 9051`, así que `-Check` no puede leer `status/bootstrap-phase` y
siempre cae al test de salida. Además, si 9050 escucha pero la salida Tor falla y
no hay ControlPort, el script concluye “está arrancando” y **nunca recomienda
puentes**.

Haz:

- Migración idempotente del torrc: si falta `ControlPort 127.0.0.1:9051`,
  añadirlo (con copia `.bak-bridges-*` y `tor --verify-config` previo); si ya
  existe, no duplicarlo. Puede hacerlo `tor-bridges.ps1 -EnsureControl` y el
  instalador llamarlo.
- Estado persistente: guarda `firstFailureAt` y, si no hay bootstrap y el test
  de salida falla durante ≥180 s (o entre 2 ejecuciones), clasifica como
  **bloqueado** y muestra las opciones `-Apply snowflake` / `-Apply obfs4`,
  exit 2.
- `-Restart`: comprueba que el servicio `tor` existe y queda `Running`; no
  imprimas éxito si `Restart-Service` falló.
- `-Undo` y `-Apply` con torrc ausente: valida rutas antes de `Test-Path ''` y da
  un error claro (exit 4).
- `-Apply ... -DryRun` no debe abortar por falta de plugin: muestra el plan y
  advierte; solo aborta al aplicar de verdad sin `-Force`.
- Añade `-TorrcPath` (o `-TorDir` con torrc explícito) para poder probar con una
  copia temporal sin tocar el torrc real.
- Valida `-BridgeLine` obfs4: debe contener `obfs4` y `cert=`; rechaza líneas
  vacías o duplicadas y aplica una sola vez el bloque (idempotente).

### P1-2 — `rotate-upstream.ps1`: robustez y estado

- Renombra `$profile` a `$dnsProfile`: `$PROFILE` es una variable automática de
  PowerShell y PSScriptAnalyzer puede marcarlo.
- Si se ejecuta sin `-Restart` y el servicio está `Running`, avisa de que AdGuard
  puede sobrescribir el YAML (igual que `apply-dns-profile.ps1`).
- Solo marca `verified=true` si realmente se comprobó por `127.0.0.1:53` tras
  reiniciar; si no, guarda `verified=false` y avisa.
- Permite leer candidatos de `.env` (`UPSTREAM_CANDIDATES=...`) manteniendo los
  valores por defecto; en `privacy` sigue restringido a `5335` (sin terceros).
- Rollback: restaura el backup si falla `--check-config` **o** la sonda posterior
  por 53; conserva el estado de la rotación fallida para diagnóstico.

### P1-3 — Alertas externas

- En `fortress-health.ps1` / `fortress-alerts.ps1`: fuerza TLS 1.2+ antes de
  Telegram en PowerShell 5.1
  (`[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12`).
- Valida `NTFY_URL`: solo `https://` o `http://127.0.0.1` / `localhost`; rechaza
  el resto para no enviar el nombre del equipo en claro. Documenta que el aviso
  incluye equipo, nivel, código, mensaje y hora (nunca consultas).
- Añade una prueba local reproducible (listener HTTP en `127.0.0.1`, `.env`
  temporal) para ntfy y un mock para Telegram; verifica rate-limit
  (`ALERT_MIN_INTERVAL`) y que con `ALERTS_ENABLED=0` no hay ninguna petición.
- En `watchdog.ps1`: mueve `Add-FortressEvent TOR_PORT_DOWN` dentro del
  cooldown/transición (no en cada ciclo) para no inflar `fortress-events.jsonl`;
  la alerta ya está limitada por estado.

### P1-4 — Linux nftables

`scripts/linux/nftables-fortress.sh`:

- `meta skuid "debian-tor"` falla si el usuario no existe. Resuelve el UID
  numérico (`id -u "$TOR_USER"`) y falla con mensaje claro; permite
  `--tor-uid N`.
- `--dry-run` solo imprime; añade `--check` que ejecute `nft --check -f` cuando
  `nft` exista.
- Documenta persistencia (`include "/etc/nftables.d/fortress.nft"` en
  `/etc/nftables.conf`) sin editar archivos del sistema automáticamente.
- Pasa `bash -n` y `shellcheck` (si está disponible) sin errores.

### P1-5 — Desinstalador e instalador

- `scripts/uninstall_fortress.ps1`: añade
  `AdGuardHome_Fortress_UpstreamRotate` a la lista de tareas; elimina también
  `data\alert-state.json`, `data\tor-bridges.state.json` y
  `data\upstream-rotation.state.json` (solo estado, nunca configuración) y las
  copias `torrc.bak-bridges-*` / `AdGuardHome.yaml.bak-rotation-*` si el usuario
  confirma.
- `scripts/install_fortress.ps1`: para instalaciones existentes, **añade** a
  `config/.env` solo las claves que falten (`UPSTREAM_ROTATION`,
  `ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`, `TELEGRAM_BOT_TOKEN`,
  `TELEGRAM_CHAT_ID`, `ALERT_MIN_INTERVAL`) sin sobrescribir valores; conserva la
  ACL. Hazlo idempotente y pruébalo dos veces.
- Comprueba que ejecutar el instalador dos veces no duplica tareas, reglas ni
  bloques (`-DryRun` y ejecución real en una VM o copia).

### P1-6 — Documentación, versión y bilingüismo

Todo debe quedar coherente con **2.1.0** y **27 comprobaciones**:

- `README.md` y `README.en.md`: “Versión actual 2.1.0”, “Suite final 27/27”,
  secciones nuevas de puentes, rotación, alertas y nftables; tabla de scripts;
  claves `.env`.
- `CHANGELOG.md` y `CHANGELOG.en.md`: entrada `## [2.1.0] - 2026-12-01` con las
  cuatro funciones, archivos nuevos, migración (reejecutar instalador / añadir
  claves `.env`), evidencia 27/27 y límites conocidos (Telegram no probado en
  local; privacy requiere Unbound).
- `docs/ROADMAP.md` / `.en.md` y `docs/ROADMAP-3.0.0.md` / `.en.md`: marca `[x]`
  los cuatro ítems de 2.1.0 y actualiza “Hecho cuando” con la evidencia real.
  No cambies los informes históricos con fecha (`VERIFICACION-2026-11-28`,
  `DNS-ALL-INTERFACES-2026-11-28`, `RELEASE-NOTES` antiguos): ahí el 23/23 es
  histórico y correcto.
- `docs/INSTALACION-FACIL.md` / `.en.md`: ejemplo de salida 27/27 y pasos nuevos.
- `docs/LINUX.md` / `.en.md`: sustituye el ejemplo suelto por la referencia a
  `scripts/linux/nftables-fortress.sh` y sus flags.
- `docs/TROUBLESHOOTING.md` / `.en.md`: añade “Tor bloqueado: puentes”, “alertas
  que no llegan”, “rotación revertida”.
- `docs/ARCHITECTURE.md` / `.en.md`: componentes nuevos (bridges, rotation,
  alerts, nftables).
- `docs/RELEASE-NOTES.md` / `.en.md`: sección 2.1.0 al principio (es la base del
  cuerpo de release).
- Si creas un documento nuevo, crea su `.en.md` y el selector;
  `markdownlint-cli2 "**/*.md"` debe seguir en 0 incidencias.

## 5. P2 — Prevención para que no vuelva a pasar

1. Añade `tools/check-ps-param-collisions.ps1`: usa el AST de PowerShell para
   detectar asignaciones a variables cuyo nombre coincida (case-insensitive) con
   un parámetro `[switch]` del mismo script. Debe fallar con exit 1 listando
   archivo y línea. Ejecútalo en el job `scripts` de
   `.github/workflows/main.yml`.
2. Añade al job `node` o `docs`: `bash -n scripts/linux/*.sh` y
   `shellcheck scripts/linux/*.sh` (si shellcheck está disponible en
   `ubuntu-latest`).
3. Añade una comprobación de consistencia de versión: `package.json` == primera
   entrada de `CHANGELOG.md` == línea “Versión actual” de `README.md` ==
   “Current version” de `README.en.md`. Falla el job si no coinciden.
4. Añade una comprobación de cobertura de despliegue: todo `scripts/*.ps1` debe
   estar en `$scriptsToCopy` de `install_fortress.ps1` o en una lista explícita
   de exclusiones justificadas.
5. Mantén PSScriptAnalyzer en CI (0 errores). Instálalo en local y ejecútalo
   antes de dar por terminado:

   ```powershell
   Install-Module PSScriptAnalyzer -Scope CurrentUser -Force -SkipPublisherCheck
   Invoke-ScriptAnalyzer -Path . -Recurse -Settings ./PSScriptAnalyzerSettings.psd1
   ```

6. No añadas Pester completo (es 2.3.0); pero sí pruebas manuales reproducibles
   documentadas en el CHANGELOG.

## 6. Orden de ejecución obligatorio

1. P0-1 (`$check`) → probar `-VerifyConfig` y `-Apply ... -DryRun`.
2. P0-2/P0-3 (`Set-DnsListKey` + invariantes + diff) → probar rotación en copia
   temporal y rollback.
3. P1-1 (torrc/ControlPort/detección) → probar `-Check`, `-Undo -DryRun`,
   `-Apply snowflake -DryRun`.
4. P1-2, P1-3, P1-4, P1-5.
5. P0-4 (desplegar en `C:\AdGuardHome`, tarea y watchdog).
6. P1-6 (documentación/versión) y P2 (CI).
7. Matriz de aceptación completa e informe final.

## 7. Matriz de aceptación (ejecuta y pega la salida real)

En el repo:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Force -DryRun
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
node --test tests/
python tools\validate_fortress_config.py
npx --yes markdownlint-cli2 "**/*.md"
```

Esperado: `-VerifyConfig` exit 0; `-Apply` exit 0 y bloque único; `-DryRun` solo
líneas cambiadas; suite **27/27 exit 0**; Node 12/12; validador OK;
markdownlint 0.

### Rotación segura en copia temporal (sin tocar el servidor)

- Copia `AdGuardHome.yaml` y `AdGuardHome.exe` a un `TargetDir` temporal; ejecuta
  `rotate-upstream.ps1 -TargetDir <temp> -Rotate -Force`.
- Verifica: un solo `^dns:`, un solo `^  upstream_dns:`, `dns.upstream_dns` con 2
  entradas, `--check-config` exit 0.
- Repite con `-Candidates 127.0.0.1:59999`: exit 2 y hash del YAML idéntico.
- Borra el temporal al terminar.

### Alerta de caída de Tor (≤5 min, sin servicios externos)

- Levanta un listener HTTP local en `127.0.0.1:18080` que registre POST.
- En una copia temporal de `.env` (o backup/restore del real):
  `ALERTS_ENABLED=1`, `NTFY_URL=http://127.0.0.1:18080/topic`,
  `ALERT_MIN_INTERVAL=30`.
- Detén el servicio `tor`, espera ≤120 s, confirma POST `TOR_PORT_DOWN` y que el
  cuerpo no contiene dominios ni consultas.
- Restaura Tor, el `.env` original y ejecuta la suite otra vez.

### En el servidor

- `C:\AdGuardHome\test_fortress.ps1` → 27/27 exit 0.
- `Get-ScheduledTask -TaskName AdGuardHome_Fortress_UpstreamRotate` → Ready.
- `fortress-alerts.ps1 -Status` → opt-in desactivado (o configurado), sin tokens
  visibles.
- `tor-bridges.ps1 -Check` → bootstrap 100 % o salida OK.
- `git status` sin secretos ni artefactos de prueba (`.log`, `.state.json`,
  `.bak`).

## 8. Criterios de “terminado”

- [ ] Los dos P0 reproducidos dejan de fallar con los comandos exactos de arriba.
- [ ] La rotación no puede duplicar ni corromper el YAML; invariantes y rollback
      probados.
- [ ] `C:\AdGuardHome` tiene los 3 scripts nuevos, la tarea de rotación y la
      suite de 27 comprobaciones.
- [ ] Suite repo y suite instalada: 27/27 exit 0.
- [ ] Alertas: opt-in, sin datos de consultas, rate-limit y prueba local
      documentada.
- [ ] Linux: `bash -n` + `shellcheck` OK y `--dry-run` correcto.
- [ ] Documentación bilingüe coherente con 2.1.0 y 27/27; markdownlint 0.
- [ ] CI con las comprobaciones nuevas (colisiones de parámetros, shell, versión,
      cobertura de scripts).
- [ ] `CHANGELOG` 2.1.0 con evidencia y límites; roadmap marcado; sin releases ni
      commits.
- [ ] Informe final con: comandos ejecutados, salidas, qué no se pudo probar
      (Telegram real, `PROFILE=privacy` sin Unbound) y riesgos residuales.

## 9. Prohibido

- No ejecutes `rotate-upstream.ps1 -Rotate` real sobre `C:\AdGuardHome` hasta que
  P0-2/P0-3 estén corregidos y probados en copia.
- No cambies el upstream activo, el perfil DNS ni el `.env` real sin backup y
  restauración verificada.
- No desactives reglas, tareas, firewall ni comprobaciones para “que pase” la
  suite.
- No publiques releases, no hagas `git push`, no borres la release 2.0.5, no
  reescribas los informes históricos.
- No añadas dependencias, módulos ni servicios externos nuevos.
- No mezcles 2.2.0/2.3.0 en este trabajo.

## 10. Informe final

Entrega un único informe con: defectos corregidos (archivo y función), comandos y
resultados, evidencia 27/27, estado del despliegue, documentación actualizada y
lista de lo no verificado.
