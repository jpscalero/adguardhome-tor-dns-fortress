# Analizador en tiempo real

[English](ANALYZER.en.md) · [Español](ANALYZER.md) · [Français](ANALYZER.fr.md) · [Deutsch](ANALYZER.de.md) · [Português](ANALYZER.pt.md) · [Italiano](ANALYZER.it.md) · [Polski](ANALYZER.pl.md) · [Русский](ANALYZER.ru.md) · [中文](ANALYZER.zh.md) · [العربية](ANALYZER.ar.md) · [Ελληνικά](ANALYZER.el.md) · [Svenska](ANALYZER.sv.md)

`fortress-analyzer.ps1` observa la fortaleza DNS cada minuto y repara fallos
conocidos. No envía correo, no abre conexiones salientes propias y no incluye
credenciales.

## Qué comprueba

| Área | Comprobación |
|---|---|
| Servicios | `AdGuardHome`, `tor` y `GoodbyeDPI` |
| DNS local | Consulta real a `127.0.0.1:53` por UDP y TCP |
| Tor | SOCKS `9050` y DNSPort `5350` |
| Puente 5336 | Solo si `AdGuardHome.yaml` lo declara como upstream |
| Sistema | Adaptadores no-loopback con `127.0.0.1`, IPv6 y reglas anti-fuga |
| Operación | Heartbeat del watchdog, CPU, RAM y espacio libre en `C:` |
| Fugas | Conexiones de AdGuard a 53/443/853 fuera de loopback |

## Reparaciones automáticas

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

## Estado y ejecución

```powershell
# Una pasada manual
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once

# Solo analizar, sin reparar
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once -NoRepair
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

El estado no contiene contraseñas ni el contenido de las consultas DNS.

## Cuándo registra una alerta

- Primer ciclo tras instalar o tras cambiar el estado.
- Cambio de estado (`healthy`/`degraded`).
- Cambio en la lista de incidencias o avisos.
- Recordatorio cada 30 minutos si el estado no cambia.

Las alertas quedan en `data/analyzer-events.jsonl`; no se entregan a ningún
buzón. Un fallo al registrar el evento no detiene la reparación ni el análisis.

## Límites

- El analizador no sustituye un SIEM, un EDR ni una monitorización externa. Si
  el equipo está apagado, no hay análisis.
- Puede reiniciar servicios. Si estás diagnosticando un fallo, usa `-NoRepair`
  para observar sin interferir.
- Los cambios de upstream se validan con `AdGuardHome.exe --check-config` y se
  revierten si el YAML no es válido.

## Reversión

```powershell
# Detener y eliminar la tarea del analizador
Stop-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -Confirm:$false
```

El desinstalador completo ya elimina la tarea. No borres `AdGuardHome.yaml` ni
las reglas anti-fuga para “volver atrás”: usa `scripts\uninstall_fortress.ps1`.
