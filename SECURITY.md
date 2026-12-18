# Política de Seguridad

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Versiones soportadas

| Versión | Soporte |
|---|---|
| 2.2.x | Sí (`Latest`) |
| 2.0.x – 2.1.x | Solo correcciones críticas |
| 1.x | No |

## Cómo reportar una vulnerabilidad

El proyecto **AdGuard Home DNS Fortress** se toma muy en serio la seguridad de su cadena de privacidad y evasión de censura.

Si descubres una vulnerabilidad, fuga de DNS, mecanismo de bypass o exposición de credenciales:

1. **NO** abras un *issue* público en GitHub.
2. Envía el reporte de forma privada mediante [GitHub Security Advisories](https://github.com/jpscalero/adguardhome-tor-dns-fortress/security/advisories/new) o contactando con el mantenedor del repositorio.
3. Incluye pasos reproducibles, versión de PowerShell/Node.js, compilación de Windows y extractos de logs relevantes (**sin credenciales ni IPs reales**).

## Principios de arquitectura de seguridad

- **Cero fugas DNS en claro**: en los perfiles `tor`/`speed`/`censorship` todo el tráfico DNS saliente pasa por Tor SOCKS5 (`127.0.0.1:9050`) hacia DoH cifrado (`fallback_dns: []`, fail-closed). El perfil `privacy` usa Unbound recursivo en loopback con `qname-minimisation` y DNSSEC local (ver límites de transporte en [docs/LIMITS.md](docs/LIMITS.md)).
- **Integración no destructiva con Windows**: no se desactivan servicios esenciales del sistema ni se renombran ni alteran DLL protegidas (`ServiceDll` intacto).
- **Cero secretos en el repositorio**: no se guardan contraseñas, claves privadas ni tokens en Git; en local `config/.env` se protege con ACL restringidas y Windows DPAPI.

## Alcance

Se consideran vulnerabilidades de este proyecto:

- ejecución de código no deseada a través de los scripts o lanzadores;
- exposición de credenciales (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, `TOR_CONTROL_PASSWORD`, tokens o sal de hash);
- fugas de DNS que la documentación afirme evitar;
- elevación de privilegios desde las tareas programadas o los servicios;
- denegación de servicio local provocada por el watchdog o el failsafe.

**Fuera de alcance**: vulnerabilidades propias de AdGuard Home, Tor, Unbound o GoodbyeDPI (repórtalas a sus proyectos oficiales), y los compromisos de diseño documentados en [docs/LIMITS.md](docs/LIMITS.md).

## Compromisos

- Acuse de recibo en menos de 72 horas.
- No se abre ningún *issue* público hasta que exista corrección o mitigación.
- Se acredita al informante salvo que pida anonimato.
- Este proyecto se mantiene sin ánimo de lucro y sin garantías (ver `LICENSE`).
