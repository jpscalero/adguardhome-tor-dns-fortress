# 🏛️ Arquitectura de Seguridad y Privacidad Multicapa

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Diagrama de Flujo de Datos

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

## Principios Fundamentales del Diseño

### 1. Resistencia a Fugas (Zero-Leak Policy)
* **EDNS Client Subnet (ECS) Desactivado**: Ni tu IP pública ni la subred de tu ISP se transmiten en las cabeceras DNS a los servidores destino.
* **Bloqueo AAAA Forzado**: En entornos donde el proveedor o la VPN no tiene túnel IPv6 completo, las peticiones IPv6 se cancelan de inmediato para evitar bypass de consultas DNS no enrutadas.
* **Refuse ANY**: Se deniegan automáticamente consultas de tipo `ANY` para prevenir amplificación DNS y reconocimiento de infraestructura.

### 2. Anonimización por Multi-Salto
* Ningún resolvedor DNS upstream conoce la IP real del usuario. Todos los paquetes DoH son transmitidos a través del circuito Tor (3 saltos: Entry Guard -> Middle Relay -> Exit Relay).
* Las consultas a servidores suizos y austriacos se ejecutan en modo **Paralelo Competitivo** (`parallel`), aceptando la respuesta criptográficamente verificada más rápida (DNSSEC).

### 3. Evasión de Inspección Profunda (Anti-DPI)
* **GoodbyeDPI** opera a nivel de paquete en el kernel de Windows a través de `WinDivert`. Fragmenta el handshake inicial TLS e inyecta paquetes SNI desfasados para neutralizar cualquier firewall estatal, corporativo o de ISP que intente registrar las consultas o bloquear sitios web.

### 4. Inteligencia Artificial Centinela y Tráfico Señuelo
* **`ai_dns_guard.js`**: Inspecciona continuamente el log de consultas en memoria. Calcula la entropía de Shannon para detectar dominios DGA (típicos de malware) y analiza la desviación estándar de los intervalos temporales para neutralizar beacons periódicos de troyanos C2.
* **`decoy_dns.js`**: Emite periódicamente consultas a dominios académicos, culturales y de código abierto con jitter aleatorio para frustrar el análisis de perfiles de navegación y correlación temporal de tráfico.

---

## Perfil recursivo propio (Fase 5)

El perfil por defecto (`tor`) usa un puente local para que AdGuard Home no abra
conexiones DNS directas:

```text
Aplicación -> 127.0.0.1:53 (AdGuard Home)
           -> 127.0.0.1:5336 (doh-tor-bridge.js)
           -> 127.0.0.1:9050 (Tor SOCKS5)
           -> 9.9.9.9:443 (Quad9 DoH primario) / 1.1.1.1:443 (respaldo)
```

* `http_proxy` solo cubre el cliente HTTP de AdGuard (listas, actualizaciones);
  `dnsproxy` no admite `socks5://` en upstreams. El puente es el que habla con
  Tor; AdGuard solo usa loopback.
* El puente valida el certificado TLS (`dns.quad9.net` / `cloudflare-dns.com`),
  reenvía el bit DO, añade *EDNS0 Padding* RFC 8467 y no resuelve nombres fuera
  de Tor. `.onion` se queda en `127.0.0.1:5350`.
* Sin fallback directo: si el puente cae, el DNS falla cerrado. El watchdog y
  la tarea `AdGuardHome_Fortress_DoHBridge` lo relanzan.

El perfil `privacy` cierra la dependencia de Quad9:

```text
Aplicación -> 127.0.0.1:53 (AdGuard Home)
           -> 127.0.0.1:5335 (Unbound recursivo)
           -> raíz DNS -> TLD -> autoritativo
```

* **Unbound** escucha solo en loopback, valida DNSSEC desde la raíz, aplica
  qname minimisation y no escribe log de consultas.
* **Sin terceros**: ningún resolutor intermedio ve el patrón; solo los
  servidores autoritativos de cada dominio, que ya forma parte de la resolución
  normal de Internet.
* **Coste**: más latencia en caché fría (varias consultas por nombre nuevo) y
  dependencia de la salida 53/UDP. La caché de AdGuard Home sigue absorbiendo
  las consultas repetidas.
* **Conmutación**: `scripts/apply-dns-profile.ps1` reescribe únicamente el
  bloque `FORTRESS-UPSTREAM`, valida con `AdGuardHome.exe --check-config` y
  revierte si algo falla. `-Profile tor` vuelve al puente DoH; `-Profile
  privacy` usa Unbound en 5335.

## Capa anti-manipulación

La fortaleza asume que el equipo puede estar comprometido por malware
oportunista, no por un atacante con control total del kernel:

| Control | Script | Efecto |
|---|---|---|
| ACL de solo lectura | `protect-fortress.ps1` | Usuarios no escriben scripts, lanzadores ni configuración |
| Recuperación de servicios | `protect-fortress.ps1` | `sc failure` reinicia AdGuardHome, tor, GoodbyeDPI y unbound |
| Watchdog con repetición | `install_fortress.ps1` | Si lo matan, el Programador lo relanza en ≤ 5 min |
| Guardián | `watchdog-guard.ps1` | Cada 10 min repara heartbeat, servicios, reglas y hashes |
| Integridad | `integrity-check.ps1` | Manifiesto SHA256 y copia base restaurable |
| Firewall entrante | `protect-fortress.ps1` | Panel, SOCKS, control, DNSPort y Unbound cerrados al exterior |

Ningún control local detiene a un administrador malicioso con acceso físico;
lo que hacen es eliminar las vías triviales y dejar rastro en `guard.log`.


## Endurecimiento de red y Tor (2.1.0)

| Componente | Script | Función y salvaguardas |
|---|---|---|
| Puentes Tor asistidos | `scripts/tor-bridges.ps1` | Lee `ControlPort 9051` (migrable con `-EnsureControl`) o fallos de salida persistentes (`firstFailureAt`); aplica `snowflake`/`obfs4` solo tras `tor.exe --verify-config` y backup `.bak-bridges-*`. |
| Rotación verificada | `scripts/rotate-upstream.ps1` | Prueba resolución y bit DNSSEC `AD` en `5336`/`5350`/`5335` (restringido a `5335` en `privacy`), valida invariantes YAML + `--check-config` y revierte si falla el puerto `53`. Opt-in (`UPSTREAM_ROTATION=1`). |
| Alertas externas opt-in | `scripts/fortress-alerts.ps1` | Envía solo equipo, nivel, código, mensaje fijo y hora UTC por `ntfy` (`https://` o loopback) o Telegram (TLS 1.2+), con rate-limit `ALERT_MIN_INTERVAL`. Sin consultas DNS. |
| Anti-fuga Linux | `scripts/linux/nftables-fortress.sh` | Tabla aislada `inet fortress` con UID numérico de Tor (`--tor-uid N`), `--dry-run` y `--check` (`nft --check -f`), sin editar `/etc/nftables.conf` automáticamente. |

## IDS Pasivo de Red (Snort 2.9.x Win64)

Como capa opcional de visibilidad perimetral en Windows 11 (`scripts/setup-snort.ps1`), **Snort 2.9.x Win64** captura en modo pasivo sobre la interfaz física LAN mediante **Npcap** (`LoopbackSupport=1`), coexistiendo sin conflicto con `WinDivert` (GoodbyeDPI) y sin tocar el puerto `53`:

- **Reglas locales (`config/local.rules`, 27 reglas `SID 1000001`–`1000081`)**: detectan acceso a dominios monitorizados, pings ICMP en LAN, escaneos Nmap (SYN/FIN/XMAS/NULL/Payload), intentos SSH (`:22`) y RDP (`:3389`), fugas DNS (`:53`) o DoT (`:853`) fuera de AdGuard/Tor, tráfico de descubrimiento local (mDNS/LLMNR/NBT-NS) y ataques WPAD.
- **Persistencia y rotación**: servicio `SnortIDS` vía NSSM (`AppDirectory=C:\Snort\bin`, dependencia `npcap`), supervisado por `watchdog.ps1` y rotado automáticamente con `scripts/snort-logrotate.ps1`.
- **Notificaciones push privadas (`scripts/snort-notify.ps1`)**: vigila `C:\Snort\log\alert.ids` como cuenta de privilegios mínimos (`S-1-5-19`), protege la URL/token `ntfy` de alta entropía con Windows **DPAPI** (`C:\Snort\etc\notify.env`), sanitiza IPs internas IPv4/IPv6, aplica *rate-limit* con agrupación de ráfagas y envía preferentemente a través de Tor SOCKS5 (`127.0.0.1:9050`).
- **Comprobación y vuelta atrás**: `COMPROBAR_SNORT.cmd` / `verify_snort.ps1` y `revert_snort.ps1` (detalles en [SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.md)).
