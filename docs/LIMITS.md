# Qué NO protege esta fortaleza

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

Documento de honestidad técnica. Si algo de aquí te sorprende, el README te ha
vendido más de lo que el software puede dar. Cada límite incluye la mitigación
disponible hoy en el repositorio.

## 1. El destino final sigue viéndote

Tor oculta tu IP al resolutor y a los nodos intermedios, pero **el sitio web al
que te conectas te identifica igual**: sesión iniciada, cookies, fingerprint del
navegador, zona horaria, idioma. Si entras en tu correo con Tor, el correo sabe
quién eres.

- Mitigación: `scripts/harden-browser-privacy.ps1` activa
  `privacy.resistFingerprinting` en Firefox (fingerprint uniforme, zona horaria
  UTC e idioma en-US), aísla cookies y desactiva WebRTC; Chrome/Edge bloquean
  cookies de terceros. Aun así, **una sesión iniciada te identifica**: usa un
  perfil sin cuentas para navegar y otro distinto para el correo.

## 2. El resolutor DoH ve tus consultas (y `privacy` las expone al ISP)

El perfil por defecto `tor` envía el DNS a **Quad9 (`9.9.9.9`/`149.112.112.112`)**
con respaldo **Cloudflare (`1.1.1.1`/`1.0.0.1`)** por DoH a través del puente local
y de Tor (con *EDNS0 Padding* RFC 8467 en bloques de 128 bytes, sin cabecera
`User-Agent` única y rotación `IsolateSOCKSAuth`; configurable solo a Quad9 vía
`DOH_UPSTREAMS` o `--upstream`). Quad9/Cloudflare no ven tu IP real ni vinculan
fácilmente sesiones largas, pero sí observan los dominios consultados en ese
circuito. El puente no resuelve nombres fuera de Tor ni usa fallback directo: si
cae, el DNS falla cerrado.

- Mitigación frente a terceros DoH: perfil `privacy` con **Unbound recursivo
  propio** (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`), que
  resuelve desde la raíz con DNSSEC local y no delega en ningún proveedor DoH.
  También `.onion` por `DNSPort` (sin terceros).
- **Compromiso real del perfil `privacy`**: Unbound realiza las consultas hacia
  la raíz, TLD y autoritativos directamente por **`53/UDP` en claro (sin Tor)**,
  por lo que **tu ISP y la red intermedia pueden observar los nombres consultados**
  (atenuado parcialmente por `qname-minimisation`). Si tu prioridad es ocultar
  las consultas a tu ISP, usa el perfil **`tor`**; si tu prioridad es evitar
  resolutores DoH concentrados, usa **`privacy`**. El cambio es reversible.

## 3. El centinela AI envía dominios a Google (modo `full`)

`ai_dns_guard.js` consulta la API de Gemini para confirmar si un dominio es
malicioso. En modo `full` **el dominio sospechoso sale del equipo**. Es el
compromiso más grande del diseño y por eso existe `AI_MODE`:

| Modo | Qué se envía | Cuándo usarlo |
|---|---|---|
| `off` | Nada | Máxima privacidad; solo heurísticas locales |
| `aggregate` (por defecto) | Hash con sal del apex, entropía y estadísticas de beacon | Uso diario |
| `local` | Nada; decide un modelo local en `127.0.0.1:11434` (Ollama) | Quien tenga GPU/RAM |
| `full` | Dominio completo | Depuración o máxima detección |

- Consecuencia práctica: en `aggregate` el modelo no puede ver el dominio, así
  que la tasa de acierto baja. Se compensa con reglas locales. Con `AI_USE_TOR=1`
  (activo por defecto), las peticiones a Gemini salen por Tor SOCKS5 (`9050`)
  en modo *fail-closed* para no exponer tu IP real a Google, y los secretos en
  `config/.env` pueden cifrarse en reposo con `scripts/protect-env-secrets.ps1`
  (Windows DPAPI).

## 4. DNSSEC depende del upstream

`enable_dnssec: true` hace que AdGuard Home marque como fallidas las respuestas
sin validación válida, pero **la validación la hace el resolutor de arriba**. En
el perfil `tor` validan Quad9/Cloudflare; el puente solo reenvía el bit DO y las
respuestas sin tocarlas. En el perfil `privacy`, Unbound valida DNSSEC
localmente desde la raíz. Comprobación incluida: `dnssec-failed.org` debe ser
rechazado.

## 5. Fugas que la fortaleza no controla

- **DoH propio del navegador**: Chrome, Edge y Firefox pueden activar su propio
  DoH y saltarse AdGuard. Mitigación en `scripts/harden-browser-doh.ps1`.
- **Aplicaciones con DNS embebido**: algunos clientes (juegos, VPN comerciales,
  cierto software de seguridad) resuelven por su cuenta. Las reglas de firewall
  bloquean `53/UDP`, `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` y el
  puerto `443` TCP/UDP directo hacia resolutores DoH públicos conocidos
  (`1.1.1.1`, `8.8.8.8`, `9.9.9.9`, `94.140.14.14`, etc.), aunque no cubren
  servicios DoH desconocidos detrás de un proxy o dominio arbitrario en `443`.
- **IPv6**: con `aaaa_disabled: true` se evitan filtraciones por AAAA, a costa de
  romper servicios IPv6-only. Si la pila IPv6 está habilitada, el DNS IPv6 se
  fija en `::1` en las interfaces no-loopback con IP; con
  `DisabledComponents=255` solo se configura IPv4 y no hay direcciones IPv6 que
  puedan filtrarse. Documentado en `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6. Latencia y anonimato se pelean

Cada consulta fría cruza tres saltos de Tor antes de llegar al DoH. Medido en
equipo real: 200-500 ms en frío, 2-3 ms en caché, `google 204` en 0,2-0,5 s. Si
alguien promete "DNS instantáneo y anónimo", está mintiendo en una de las dos.

## 7. No hay protección ante un host comprometido

Si hay malware con privilegios de administrador, **puede** desactivar el
watchdog, las reglas de firewall y el servicio: un administrador tiene la última
palabra. Esta fortaleza protege la **capa DNS**, no sustituye un EDR.

- Mitigación implementada (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
  `integrity-check.ps1`): ACL de solo lectura, recuperación automática de
  servicios, watchdog con repetición cada 5 minutos, guardián cada 10 minutos,
  reglas entrantes y manifiesto SHA256 con restauración. Sube el coste y cierra
  las vías triviales; no detiene a un atacante con control total del kernel.
- `scripts/harden-network-protocols.ps1` desactiva LLMNR, NetBIOS sobre TCP/IP,
  WPAD y SMBv1: cierra el envenenamiento de nombres y el relevo NTLM en la LAN.
  No protege si el router está comprometido.
- **Inspección pasiva con Snort IDS (`scripts/setup-snort.ps1`)**: detecta
  escaneos, accesos SSH/RDP, fugas DNS/DoT y tráfico mDNS/LLMNR/WPAD en el
  adaptador físico, pero **opera en modo IDS pasivo (alerta, no bloquea inline)**;
  en Wi-Fi sin *Monitor Mode*, el firmware 802.11 descarta tráfico unicast entre
  otros equipos de la LAN, y el tráfico `127.0.0.1` circula por `\Device\NPF_Loopback`.
- Lo que sí aporta el núcleo: el centinela detecta DGA y beaconing, y el failsafe
  evita que una caída te deje sin red.

## 8. Efectos secundarios conocidos

- `SharedAccess` desactivado (necesario para liberar el puerto 53) **rompe el
  punto de acceso móvil de Windows**. El tethering USB sigue funcionando.
- Portales cautivos (hoteles, aeropuertos, campus universitarios) y VPNs
  incompatibles con bloqueo `:53` / *Kill-Switch* pueden cortar la red hasta
  pausar temporalmente la fortaleza (tareas supervisoras + `scripts/failsafe-dns.ps1 -Restore`);
  consulta el procedimiento paso a paso en [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.md#uso-en-universidades-centros-de-trabajo-y-con-vpn).
- Con `safe_search` activo, las búsquedas salen filtradas por diseño.

## 9. Ámbito legal

Este software evita censura y protege la privacidad DNS. El uso que se haga de
él es responsabilidad de quien lo instala, y en algunos países la elusión de
controles de red está regulada. No se ofrece ninguna garantía: ver `LICENSE`.
