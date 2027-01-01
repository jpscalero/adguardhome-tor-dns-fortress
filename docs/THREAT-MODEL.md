# 🔐 Modelo de Amenazas y Matriz STRIDE / LINDDUN (v3.0.0)

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Activos Críticos Protegidos

| Activo | Ubicación | Protección aplicada | Impacto si se compromete |
| :--- | :--- | :--- | :--- |
| **Credenciales del panel AdGuard** | `C:\AdGuardHome\config\.env` | Cifrado Windows **DPAPI `LocalMachine`** + ACL `SYSTEM`/`Administradores` sin `Users`/AppContainer | Control total del filtrado y upstreams DNS |
| **Token Bearer API Fortress XDR** | `C:\FortressXDR\config\api.token` | 256 bits CSPRNG, solo `127.0.0.1:18443`, comparación constante (`hmac.compare_digest`) | Acceso local a telemetría o inyección de consultas falsas |
| **Sales HMAC (DNS Guard y XDR)** | `data/ai_salt.txt`, `C:\FortressXDR\config\hmac.salt` | 256 bits efímeras/locales; ningún dominio en claro se persiste en caché/incidentes | Reversión por diccionario de hashes de dominios |
| **Modelos ONNX y GGUF (XDR)** | `C:\FortressXDR\models\` | Manifiesto SHA-256 obligatorio fail-closed (`xdr_integrity.py`) | Envenenamiento de veredictos o ejecución maliciosa |
| **Topic secreto `ntfy` Snort** | `C:\Snort\etc\notify.env` | DPAPI `LocalMachine` + ACL por ámbitos (`SYSTEM`, `Administradores`, `S-1-5-19:R`) | Recepción no autorizada de metadatos de alertas IDS |
| **Querylog y estado en vivo** | RAM (`AdGuardHome`), `data/` | `querylog` 1 h en RAM, `statistics` 24 h, ACL restringida en `data/` y `logs/` | Perfilado de hábitos de navegación |
| **Identidad de red (IP pública)** | Fuera del host | Túnel Tor 3 saltos + `IsolateSOCKSAuth` + bloqueo DoT/DoQ/DoH directo | Correlación directa de identidad por el ISP o resolutor |

---

## Perfil de Adversarios y Mitigaciones Reales

| Adversario | Capacidades | Defensas activas en v3.0.0 |
| :--- | :--- | :--- |
| **ISP con DPI / Censura** | Inspección DNS `:53`, bloqueo SNI/IP, secuestro NXDOMAIN | DoH sobre Tor (`5336 -> 9050`), *EDNS0 Padding* 128 B, DNSSEC, GoodbyeDPI y puentes `obfs4`/`snowflake` (`tor-bridges.ps1`) |
| **Resolutor DNS de terceros** | Registro y perfilado de consultas | Perfil `tor` sin IP del usuario (rotación circuitos); perfil `privacy` con **Unbound recursivo** sin terceros |
| **Malware local sin privilegios** | Lectura de archivos, bypass DNS a IP literal, DGA, beaconing, inyección RWX | ACLs sin `Users`/`S-1-5-21-...`, bloqueo WFP `:53`/`:853`/IPs DoH, AI DNS Sentinel (18 features), Fortress XDR (4 ONNX + Sysmon + DNS Bypass + JA4 + Memscan) y Snort (76 reglas) |
| **Atacante en LAN** | Escaneo Nmap, fuerza bruta SSH/RDP/SMB, WinRM/WMI, WPAD, LLMNR/NBT-NS | LLMNR/NetBIOS/WPAD/SMBv1 desactivados, firewall entrante en puertos internos y Snort IDS 76 reglas con alerta vía Tor |
| **Prompt Injection vía dominios/logs** | Nombres DNS, `cmdline` o User-Agents manipulados buscando engañar al LLM 8B | Aislamiento estricto `<<< >>>` en `xdr_llm_orchestrator.py`, esquema JSON forzado, consenso con **Abogado del Diablo** y `DRY_RUN=1` por defecto |
| **Malware con privilegios Administrador** | Modificación de scripts, parada de servicios o reglas | Recuperación `sc failure`, Watchdog + Guardián + Analizador, manifiesto SHA-256 + Authenticode. **No es invencible** (ver [LIMITS.md](LIMITS.md) y Roadmap v4.0–v5.0) |

---

## Matriz STRIDE / LINDDUN Resumida

| Categoría | Amenaza concreta | Mitigación implementada | Verificación |
| :--- | :--- | :--- | :--- |
| **Spoofing** | Secuestro DNS/WPAD/LLMNR en LAN o spoofing de respuesta DNS | DNSSEC, `harden-network-protocols.ps1`, Snort `1000060`–`1000072` | `test_fortress.ps1` (#6, #22, #29) |
| **Tampering** | Alteración de scripts `.ps1`, modelos ONNX/GGUF o `AdGuardHome.exe` | ACLs sin `Users` ni SIDs residuales, `integrity-check.ps1` (SHA-256 + Authenticode), `xdr_integrity.py` | `integrity-check -Verify`, `test_v45.py` |
| **Repudiation** | Borrado silencioso de logs o parada de sensores | Sysmon + Security ID `1102`, `watchdog-guard.ps1`, `analyzer-events.jsonl`, `alert.ids` rotado | `test_fortress.ps1` (#13, #19, #29) |
| **Information Disclosure / Linkability** | Fuga de consultas DNS, `.onion`, secretos CLI o IP real en `ntfy` | Failsafe fail-closed, DPAPI, ficheros efímeros sin secretos CLI, `snort-notify.ps1` fail-closed vía Tor, hashes HMAC con sal | `guard.test.js`, `test:ai`, `gitleaks` |
| **Denial of Service** | Secuestro puerto 53 (`SharedAccess`), caída de circuitos Tor o fuga VRAM | `IcsDnsEnabled=0`, Watchdog v3.1 escalonado, `doh-tor-bridge.js` cooldown acotado, limpieza huérfanos `llama-server.exe` | `guard.test.js` (#131–#140), `test_v45.py` |
| **Elevation of Privilege** | Escritura en scripts ejecutados por tareas `SYSTEM` o `LOCAL SERVICE` | `Assert-SnortScriptNotUserWritable`, purga ACEs residuales en `Grant-Acl` y `Set-FortressPathAcl`, `ControlPort` con `CookieAuthentication 1` | `npm run test:admin` (3/3), `test_fortress.ps1` (#20, #28) |

---

## Superficie de Ataque Propia del Proyecto

1. **Tareas programadas bajo `SYSTEM`:** exigen integridad absoluta de la carpeta de instalación; mitigado con ACLs protegidas sin herencia, purga de SIDs no privilegiados y evolución hacia `AllSigned` + cuentas `NT SERVICE` (Issue `#29`).
2. **Puertos loopback (`53`, `3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`):** accesibles solo desde `127.0.0.1` y bloqueados en firewall entrante; la API XDR (`18443`) exige token Bearer 256-bit y `ControlPort` (`9051`) exige cookie.
3. **Dependencia de binarios externos:** `descargar-componentes.ps1` fija hashes SHA-256 y valida Authenticode; `fortress-xdr` valida SHA-256 de cada modelo `.onnx` y `.gguf` antes de inferir.

---

## Supuestos y Fuera de Alcance

- **Supuestos:** el equipo no está comprometido en kernel/UEFI al instalar, la cuenta administradora es exclusiva del propietario y el reloj del sistema es fiable para DNSSEC/TLS.
- **Fuera de alcance en v3.0.0:** anonimato frente a sitios donde el usuario inicia sesión personal, adversario global con correlación extremo-a-extremo sobre toda la red Tor, o malware con privilegios de kernel (abordado parcialmente en Roadmap v4.0 WFP y v5.0 Hyper-V Whonix; ver [LIMITS.md](LIMITS.md)).
