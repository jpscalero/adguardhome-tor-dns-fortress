# Analizador en tiempo real y correo privado

Esta guía cubre dos piezas nuevas de la versión **2.0.5**:

1. `scripts/fortress-analyzer.ps1`: observa la fortaleza cada minuto y repara
   fallos conocidos.
2. `scripts/alert-email.ps1`: entrega avisos por SMTP TLS o genera un mensaje
   `.eml` local privado.

No hay ninguna cuenta, dirección, contraseña ni token en el repositorio.

## Analizador

### Qué comprueba

| Área | Comprobación |
|---|---|
| Servicios | `AdGuardHome`, `tor`, `GoodbyeDPI` |
| DNS local | Consulta real a `127.0.0.1:53` por UDP y TCP |
| Tor | SOCKS `9050` y DNSPort `5350` |
| Puente 5336 | Solo si `AdGuardHome.yaml` lo declara como upstream |
| Sistema | Adaptadores no-loopback con `127.0.0.1`, IPv6 y reglas anti-fuga |
| Operación | Heartbeat del watchdog, CPU, RAM y espacio libre en `C:` |
| Fugas | Conexiones establecidas de AdGuard a 53/443/853 fuera de loopback |

### Reparaciones automáticas

El analizador solo aplica cambios acotados y registra cada uno:

- Arranca servicios detenidos.
- Reaplica `127.0.0.1` en adaptadores que lo hayan perdido.
- Reactiva las reglas de firewall `AdGuard_Block_*`.
- Si el puente 5336 está configurado pero roto y `5350` responde, cambia el
  upstream a `127.0.0.1:5350` con respaldo y validación `--check-config`.
- Tras dos ciclos con DNS caído, reinicia AdGuard con un enfriamiento de cinco
  minutos para no entrar en un bucle.
- Purga la caché DNS al terminar.

No cambia `protection_enabled`, no activa Safe Browsing, no toca las listas de
filtros y no deshabilita el firewall.

### Estado y ejecución

```powershell
# Una pasada manual
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once

# Solo analizar, sin reparar
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once -NoRepair

# Sin intentar SMTP (el .eml local se sigue generando)
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once -NoEmail
```

La tarea `AdGuardHome_Fortress_Analyzer` se ejecuta cada minuto con la cuenta
actual en S4U, ventana oculta, instancia única y límite de cinco minutos. El
instalador la registra y el desinstalador la elimina.

Ficheros:

| Ruta | Contenido |
|---|---|
| `data/analyzer-state.json` | Último estado, incidencias, métricas y reparaciones |
| `data/analyzer-events.jsonl` | Historial de alertas y reparaciones |
| `analyzer.log` | Log rotado a 2 MB |
| `data/private-mail/*.eml` | Mensajes locales de alerta |

El estado no contiene contraseñas ni el contenido de las consultas DNS.

## Correo privado

### Qué hace y qué no hace

`alert-email.ps1` tiene dos modos independientes:

- **SMTP TLS**: envía un correo real a un buzón externo. Requiere servidor,
  puerto, remitente, destinatario y credenciales.
- **`.eml` local**: escribe un mensaje MIME completo en
  `data/private-mail` con ACL restringida. No sale del equipo y no se entrega
  a ningún buzón.

Sin servidor SMTP, remitente y destinatario **no se puede crear ni entregar un
buzón externo**. El script no inventa cuentas ni usa servicios públicos sin
consentimiento. En ese caso la entrega disponible es el `.eml` local, que se
puede abrir con un cliente de correo o revisar como texto.

### Configuración SMTP

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\alert-email.ps1 -Setup
```

El asistente pide:

- Servidor SMTP (por ejemplo, el de tu proveedor de correo).
- Remitente y destinatario.
- Usuario SMTP.
- Contraseña (no se muestra).

La contraseña se cifra con **DPAPI del usuario actual** y se guarda en
`config/alert-email.json`; no se escribe en claro ni se versiona. El archivo
está en `.gitignore` y recibe una ACL para el usuario y Administradores.

Prueba de entrega real:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\alert-email.ps1 -Test
```

Recomendaciones:

- Usa una contraseña de aplicación dedicada, no la contraseña principal.
- Prefiere TLS en el puerto 587 o el que documente tu proveedor.
- Usa un buzón dedicado solo a alertas.
- Revisa que el firewall permita la salida SMTP; las reglas anti-fuga solo
  bloquean DNS (53/853/5353), no SMTP.
- Si el proveedor exige SPF/DKIM, el remitente debe pertenecer a un dominio
  autorizado. No pongas una dirección de terceros como remitente.

### Mensaje local

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\alert-email.ps1 `
  -SaveEmlOnly -Subject "Aviso de prueba" -Body "Texto del aviso"
```

El `.eml` se guarda sin red y con permisos para el usuario actual y
Administradores. Es útil para auditar qué se habría enviado y para importarlo
en un cliente de correo.

### Cuándo alerta el analizador

- Primer ciclo tras instalar o tras cambiar el estado.
- Cambio de estado (`healthy`/`degraded`).
- Cambio en la lista de incidencias o avisos.
- Recordatorio cada 30 minutos si el estado no cambia.

Cada alerta genera un `.eml`; si existe configuración SMTP y no se usa
`-NoEmail`, también intenta el envío. Un fallo SMTP no detiene la reparación ni
el análisis: queda registrado en `analyzer-events.jsonl`.

## Privacidad y límites

- El correo no está cifrado de extremo a extremo por el script; TLS protege el
  tramo hasta el servidor SMTP. El proveedor y el destinatario pueden leerlo.
- El `.eml` local está protegido por ACL, no por cifrado en reposo. Si el
  equipo se compromete con la cuenta del usuario, el archivo es legible.
- DPAPI liga la contraseña a la cuenta y al equipo. Si se mueve la tarea a otro
  usuario, hay que volver a ejecutar `-Setup`.
- El analizador no sustituye un SIEM, un EDR ni una monitorización externa. Si
  el equipo está apagado, no hay análisis.
- El analizador puede reiniciar servicios. Si estás diagnosticando un fallo,
  usa `-NoRepair` para observar sin interferir.
- Los cambios de upstream se validan con `AdGuardHome.exe --check-config` y se
  revierten si el YAML no es válido.

## Reversión

```powershell
# Detener y eliminar la tarea del analizador
Stop-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -Confirm:$false

# Eliminar la configuración SMTP privada (no afecta al DNS)
Remove-Item C:\AdGuardHome\config\alert-email.json -Force
```

El desinstalador completo ya elimina la tarea del analizador. No borres
`AdGuardHome.yaml` ni las reglas anti-fuga para “volver atrás”: usa
`scripts\uninstall_fortress.ps1`.
