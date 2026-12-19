# Política de seguridad

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Versiones soportadas

| Versión | Soporte |
|---|---|
| 2.2.x | Sí (`Latest`) |
| 2.0.x - 2.1.x | Solo correcciones críticas |
| 1.x | No |

## Cómo reportar una vulnerabilidad

No abras una incidencia pública con detalles explotables. Usa el aviso privado (`Security > Report a vulnerability`) e incluye los pasos para reproducirlo, el impacto y la versión afectada. Respondemos en un plazo orientativo de 72 horas laborables.

Si encuentras una fuga de DNS, un bypass de ACL o una ejecución de código, no lo publiques antes de que exista un parche. Aplica estas mitigaciones inmediatas:

1. Desactiva el reenvío de puertos del router hacia este equipo.
2. Comprueba que `config/.env` solo sea legible por administradores y SYSTEM.
3. Ejecuta `COMPROBAR.cmd` y guarda `logs/` antes de cambiar la configuración.

## Principios de diseño

- **Fail-closed por defecto**: si Tor no está disponible, el perfil `tor` no usa DNS público; `fallback_dns: []` y la resolución sale por `127.0.0.1:9050` (SOCKS5) mediante el puente DoH local. Si se activa `privacy`, Unbound resuelve de forma recursiva con `qname-minimisation`.
- **Mínimo privilegio**: los servicios se ejecutan con cuentas dedicadas, las tareas con SYSTEM solo lanzan scripts con ACL de administrador y el panel escucha en `127.0.0.1`.
- **Secretos fuera de Git**: `config/.env` guarda credenciales y claves; nunca se versiona. Rota `TOR_CONTROL_PASSWORD`, `ADGUARD_PASSWORD` y `GEMINI_API_KEY` si sospechas una exposición.

## Alcance y limitaciones

Este proyecto reduce la vigilancia pasiva y el secuestro de DNS, pero no es un anonimato absoluto. Quedan fuera de alcance:

- Un atacante con administrador local o acceso físico al equipo.
- Credenciales filtradas por el usuario (por ejemplo, pegar `ADGUARD_PASSWORD`, `GEMINI_API_KEY` o `TOR_CONTROL_PASSWORD` en un chat).
- Sitios que correlacionan la sesión iniciada con tu identidad.
- Aplicaciones empaquetadas que conservan accesos heredados sobre `data/` o `logs/`.
- Defectos del firmware del router, VPN de terceros o navegadores sin aislamiento.

Las limitaciones detalladas y el modelo de amenazas están en `docs/LIMITS.md` y `docs/THREAT-MODEL.md`.

## Compromiso de divulgación coordinada

- Acusamos recibo del aviso en un máximo de 3 días laborables.
- Preparamos un parche y una prueba de regresión antes de publicar detalles.
- Acreditamos al investigador si lo solicita, salvo que prefiera el anonimato.
- Publicamos el aviso y el parche bajo la licencia del proyecto (`LICENSE`).
