# Roadmap Maestro: Fortaleza DNS 2.2.10 → 5.0.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Principio rector:** ninguna versión se publica por fecha ni por cosmética; cada hito avanza solo cuando **todos** sus criterios de salida tienen verificación automatizada en CI y comprobación real en la suite (`scripts/test_fortress.ps1`), sin sacrificar estabilidad ni prometer garantías falsas en [docs/LIMITS.md](LIMITS.md).

## Estado actual (Base `2.2.10` en producción)

El núcleo actual ya resuelve el plano DNS con garantías verificadas:

- **Cadena DNS blindada (`tor` / `speed` / `censorship` / `privacy`)**: AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 h RAM, `statistics` 24 h) conectado al puente `doh-tor-bridge.js` (`User-Agent` eliminado, *EDNS0 Padding* RFC 8467 en 128 B, rotación RFC 1929 `IsolateSOCKSAuth`, Quad9 primario + Cloudflare respaldo) o a **Unbound recursivo** (`127.0.0.1:5335`, anti-rebinding `private-address:`, `deny-any: yes`, ajuste automático de firewall y soporte Linux `--unbound-uid`).
- **Control y secretos endurecidos**: `CookieAuthentication 1` obligatorio en Tor (`ControlPort 9051`, `NumEntryGuards 1`, `MaxCircuitDirtiness 600`), cifrado DPAPI `LocalMachine` en `config/.env` (`protect-env-secrets.ps1`), bloqueo anti-bypass DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IPs DoH en `443`, Chrome/Edge/Brave/Firefox sin DoH propio ni WebRTC directo, lanzadores sin lookup inseguro en `PATH` y contenedores Docker endurecidos (`USER tor`, `cap_drop: ALL`, `read_only`).
- **Centinela AI y Señuelo privados**: consultas a Gemini tunelizadas por Tor SOCKS5 (`AI_USE_TOR=1`, fail-closed), caché anónima HMAC (`data/checked_domains.json`), cuarentena temporal con TTL (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), saneador de listas externas (`audit-filter-lists.ps1`) y generador señuelo con CSPRNG (`crypto.randomInt`) y distribución triangular.
- **IDS de host y despliegue sin fricción**: Snort 2.9.x Win64 en modo pasivo (`2.2.3`, 27 reglas, servicio `SnortIDS`, alertas `ntfy` vía Tor, rotación y reversión) e instalación en un solo doble clic (`2.2.10`, `INSTALAR-TODO.cmd`, descargas oficiales y asistente de AdGuard por API).
- **Supply chain verificada**: todas las GitHub Actions fijadas por SHA inmutable, atestación criptográfica SLSA Provenance en Releases, **CodeQL** JS, detección AST de colisiones `[switch]`, validador Mermaid y suite de **28 comprobaciones**.

---

## Arquitectura evolutiva hacia la 5.0.0

```mermaid
flowchart LR
    V22["v2.2.10<br/>DNS+Tor+DPAPI+Snort<br/>(Actual)"] --> V23["v2.3.0<br/>Endpoint Windows +<br/>Observabilidad Loopback"]
    V23 --> V24["v2.4.0<br/>SBOM + Reproducible +<br/>Sandbox CI + Fuzzing"]
    V24 --> V30["v3.0.0<br/>Paridad Linux systemd +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>Sharding Multi-DoH +<br/>ODoH + Post-Cuántico"]
    V35 --> V40["v4.0.0<br/>WFP Kernel Killswitch +<br/>Hora Tor + Anti-Forense"]
    V40 --> V50["v5.0.0<br/>Arti Rust + Vanguards +<br/>Pasarela Hyper-V Whonix"]
```

---

## Resumen de versiones hasta la 5.0.0

| Versión | Pilar principal | Meta clave |
|---|---|---|
| **2.3.0** | Blindaje de endpoint Windows y visibilidad sin telemetría | SMHNR, vigilancia `hosts`/proxy, Portal Cautivo, panel loopback, Pester |
| **2.4.0** | Cadena de suministro verificada y pruebas extremas | SBOM CycloneDX, Scorecard, binarios GPG/SHA, fuzzing, Sandbox CI |
| **3.0.0** | Paridad Linux/Router y mínimo privilegio | Unidades `systemd`, VLAN/OpenWrt, cuentas `NT SERVICE`, `AllSigned`, manifiesto HMAC |
| **3.5.0** | Anonimato DNS distribuido y criptografía post-cuántica | Sharding multi-resolutor, ODoH RFC 9230, SPKI pinning, `X25519MLKEM768` |
| **4.0.0** | Killswitch de kernel (WFP) y anti-forense completo del host | Corte `default-deny` en kernel, hora por Tor/NTS, sin `hiberfil.sys`/NCSI, MAC aleatoria |
| **5.0.0** | Fortaleza autónoma de compartimentación máxima | Motor **Arti** (Rust) + `vanguards`, pasarela aislada Hyper-V tipo Whonix, modo RAM-only, eBPF Linux, IA 100% local |

---

## 2.3.0 — Blindaje de endpoint Windows y visibilidad sin telemetría (minor)

Cierra las fugas nativas que el propio Windows provoca alrededor del DNS y da visibilidad 100% local sin enviar telemetría externa.

- [ ] **Cierre de *Smart Multi-Homed Name Resolution (SMHNR)* y devolución DNS** en `scripts/harden-network-protocols.ps1`: fijar `DisableSmartNameResolution = 1` y `UseDomainNameDevolution = 0` con reversión completa vía `-Undo`, evitando consultas paralelas silenciosas fuera de la ruta primaria cuando conviven Wi-Fi, Ethernet, VPN o Hyper-V.
- [ ] **Vigilancia anti-secuestro de `hosts`, Proxy del sistema y eventos de Firewall en tiempo real**:
  - Detectar modificaciones no autorizadas en `%SystemRoot%\System32\drivers\etc\hosts`, `ProxyEnable`, `AutoConfigURL` (PAC) y `WinHttpSettings`.
  - Suscriptor ligero de Event Log (IDs `4946`/`4947`/`4948` y cambios de estado de servicios) para restaurar reglas anti-fuga en segundos en lugar de esperar 10 min al guardián.
- [ ] **Modo temporal para Portales Cautivos (`scripts/captive-portal.ps1 -Minutes 5`)**: pausa segura para autenticarse en redes de hoteles, aeropuertos o trenes con temporizador duro obligatorio de auto-reactivación (imposible olvidar la fortaleza abierta) y purga limpia de sockets/caché al cerrar.
- [ ] **Observabilidad en loopback sin telemetría (`127.0.0.1` exclusivamente)**:
  - `scripts/fortress-status.ps1` (`npm run status`): resumen instantáneo de latencia `53` / `5336` / `9050`, estado de secretos DPAPI, reglas por perfil, último estado del Centinela AI y auditoría de filtros.
  - Panel HTML+JSON estático local y exportador de métricas Prometheus opcional en loopback (`METRICS_PORT` en `127.0.0.1`, nunca expuesto a la LAN).
- [ ] **Suite Pester + verificación de idempotencia**: tests automatizados de `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor`/`privacy`), `-DryRun` y ejecución doble de `install_fortress.ps1` sin duplicar tareas ni reglas.

**Criterios de salida (2.3.0):** SMHNR y proxy/hosts vigilados en `test_fortress.ps1` (**32/32**), `captive-portal.ps1` probado con auto-cierre real, panel/Prometheus verificados solo en `127.0.0.1` y suite Pester en verde en CI (`windows-latest`).

---

## 2.4.0 — Cadena de suministro verificada, fuzzing e integración real (minor)

Endurece la confianza de origen desde los binarios externos hasta el empaquetado reproducido y pruebas adversarias continuas.

- [ ] **Descarga y verificación criptográfica unificada de binarios (`scripts/bootstrap-binaries.ps1`)**: comprobación automática de firma **GPG oficial del Tor Project** (Tor Expert Bundle), `SHASUMS256.txt.sig` oficial de **Node.js**, y hashes/firmas fijadas en manifiesto firmado para AdGuard Home, Unbound y GoodbyeDPI (aborta en modo fail-closed si falla cualquier firma).
- [ ] **SBOM CycloneDX + Builds reproducibles deterministas**: generar `fortress-vX.Y.Z.sbom.json` en `release.yml`, empaquetar ZIP con orden y fechas canónicas (`SOURCE_DATE_EPOCH`) para verificación bit-a-bit del `SHA256`, y publicar ambos artefactos junto a la atestación SLSA Provenance.
- [ ] **OpenSSF Scorecard + commits y tags firmados**: integrar Scorecard en CI con objetivo `>= 8.5`, documentar flujo de firma SSH/GPG obligatoria para mantenedores y reglas de protección en `main`.
- [ ] **Fuzzing del parser DNS y del padding RFC 8467**: batería automatizada (`fuzz-dns.js`) lanzando miles de paquetes DNS malformados, punteros comprimidos cíclicos, longitudes límite y tramas SOCKS5 corruptas sobre `doh-tor-bridge.js`.
- [ ] **Integración aislada en Windows Sandbox (`.wsb`) / VM de CI + STRIDE formal**:
  - Entorno `.wsb` reproducible que ejecuta ciclo completo *instalar → `test_fortress.ps1` → desinstalar → verificar estado limpio*.
  - Actualizar [docs/THREAT-MODEL.md](THREAT-MODEL.md) con matriz formal **STRIDE / LINDDUN** vinculando cada amenaza directamente al ID de comprobación de la suite.

**Criterios de salida (2.4.0):** cero descargas sin verificación criptográfica, builds reproducibles comprobados en CI (`zip1.sha256 == zip2.sha256`), fuzzing sin crashes en `npm run test:fuzz` y SBOM firmado adjunto en la Release.

---

## 3.0.0 — Paridad real Linux, mínimo privilegio y código firmado (major)

Transforma la fortaleza en una plataforma multi-sistema con separación estricta de privilegios y verificación de ejecución nativa.

- [ ] **Paridad nativa Linux (`systemd`, sin Docker)**:
  - Servicios endurecidos (`DynamicUser=yes`, `ProtectSystem=strict`, `ProtectHome=yes`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, `SystemCallFilter=@system-service`) para `fortress-doh-bridge`, `fortress-watchdog`, `fortress-failsafe`, `fortress-ai-guard` y `fortress-decoy`.
  - Soporte nativo de `systemd-resolved` (`DNSStubListener=no`) e integración automática con `scripts/linux/nftables-fortress.sh` (`--tor-uid` y `--unbound-uid`).
- [ ] **Perfil Gateway LAN / OpenWrt / Raspberry Pi**:
  - Despliegue como cortafuegos DNS perimetral de red local: captura transparente (`DNAT` puerto `53` hacia AdGuard Home en la gateway) por VLAN (principal, invitados, IoT/Smart TV) impidiendo que dispositivos cerrados usen DNS propios.
- [ ] **Cuentas de servicio virtuales en Windows (`NT SERVICE\...`)**: sacar puente DoH, Decoy y Centinela AI del contexto `SYSTEM` o usuario interactivo hacia cuentas de servicio de mínimo privilegio con acceso ACL exclusivo a `data\`/`logs\`.
- [ ] **Ejecución `AllSigned` + Manifiesto firmado HMAC-DPAPI**:
  - Generador seguro de certificado de firma local (`New-FortressSigningCert`) con clave privada protegida por DPAPI/TPM no exportable para firmar todos los `.ps1` en despliegue y sustituir `-ExecutionPolicy Bypass` por `-ExecutionPolicy AllSigned` en todas las tareas programadas.
  - Sustituir `fortress.manifest.json` plano por manifiesto autenticado con **HMAC-SHA256** cuya clave vive protegida en almacén local DPAPI/LSA, impidiendo que un malware admin regenere el manifiesto tras modificar un script.
- [ ] **Contrato v3 unificado**: esquema declarativo `fortress.config.json` / esquema versionado de migración automática entre versiones sin pérdida de reglas ni secretos.

**Criterios de salida (3.0.0):** ningún proceso auxiliar corre como `SYSTEM` sin necesidad, cero scripts sin firma bajo tareas programadas Windows, paridad funcional verificada en Ubuntu/Debian/OpenWrt y migración automática probada desde `2.x`.

---

## 3.5.0 — Anonimato DNS distribuido, ODoH y criptografía post-cuántica (minor)

Elimina el punto único de observación de upstream y protege las sesiones DoH frente a captura y descifrado cuántico futuro.

- [ ] **Sharding determinista multi-resolutor**: enrutar cada dominio de forma consistente mediante HMAC con sal hacia un conjunto rotatorio de resolutores en jurisdicciones independientes (Quad9, Mullvad, DNS.SB, Wikimedia, AdGuard, LibreDNS), usando circuitos Tor disjuntos por proveedor para que **ningún resolutor único** pueda perfilar el conjunto de tus consultas.
- [ ] **Oblivious DoH (ODoH — RFC 9230) sobre Tor**: soporte en `doh-tor-bridge.js` para cifrado HPKE de extremo a extremo hacia el target pasando por un relay ODoH distinto (el relay ve el circuito Tor de salida pero no la consulta; el target descifra la consulta pero no conoce al relay de entrada ni tu circuito).
- [ ] **Pinning criptográfico SPKI + Negociación TLS Post-Cuántica (`X25519MLKEM768`)**:
  - Fijar las huellas SPKI SHA-256 (primaria + respaldo) de cada upstream DoH/ODoH para neutralizar compromiso de CAs y nodos de salida maliciosos.
  - Exigir intercambio híbrido post-cuántico cuando la versión de Node/OpenSSL lo soporte para derrotar el modelo *"harvest now, decrypt later"*.
- [ ] **Protección anti-rebinding en el puente DoH + caché desacoplada con pre-refresco con jitter**:
  - Analizar cada respuesta binaria en `doh-tor-bridge.js` bajo el perfil `tor` y descartar IPs privadas (`RFC1918`, `127.0.0.0/8`, `169.254.0.0/16`, `::1`, `fc00::/7`) devueltas para dominios públicos.
  - Añadir capa ligera de caché suavizada en el puente para evitar filtrar al resolutor upstream la cadencia exacta de TTL de la caché optimista.
- [ ] **Señuelo DNS realista de 2.ª generación**: modelos de actividad por franja horaria (reposo nocturno vs ráfagas diurnas), secuencias correlacionadas (*sitio web + CDN real + subrecursos*) y semilla criptográfica persistente por máquina para eliminar huellas compartidas entre usuarios de la fortaleza.

**Criterios de salida (3.5.0):** pruebas unitarias RFC 9230 (ODoH) + SPKI pinning negativo (rechazo ante certificado alterado), anti-rebinding verificado en puente DoH, y sharding multi-proveedor sin punto único de confianza.

---

## 4.0.0 — Aislamiento de red por Kernel (WFP), hora segura y anti-forense (major)

Asegura todo el plano de red alrededor del DNS dentro del kernel de Windows y elimina los canales secundarios de fuga y rastro forense.

- [ ] **Killswitch nativo en Kernel Windows Filtering Platform (WFP)**:
  - Módulo opcional y reversible en kernel/WFP con política **`default-deny` saliente**: bloquea todo tráfico fuera de loopback salvo `tor.exe` (o `Unbound` explícito en `privacy`), el puerto loopback `53` y una allowlist estricta de ejecutables firmados o aplicaciones autorizadas.
  - Impide que navegadores, telemetría o malware usen IPs literales, proxy embebido o DoH en puertos no estándar sin pasar por el túnel permitido.
- [ ] **Sincronización horaria anónima sin fugas (`sdwdate` / NTS sobre Tor)**:
  - Desactivar consultas en claro contra `time.windows.com` y sincronizar el reloj (crítico para Tor y TLS/DNSSEC) mediante mediana criptográfica de cabeceras `Date` HTTPS consultadas sobre circuitos Tor independientes o mediante **NTS (Network Time Security)** por ruta autorizada.
- [ ] **Eliminación de sondas de red (`NCSI`) y endurecimiento anti-forense completo**:
  - Pasar **Windows NCSI** (`msftconnecttest.com` / `dns.msftncsi.com`) a modo pasivo o verificador local para que Windows no filtre cada conexión Wi-Fi/cable antes de que cargue el navegador.
  - Desactivar hibernación (`powercfg /hibernate off` -> elimina `hiberfil.sys` donde se vuelca la memoria con querylog en RAM), activar `ClearPageFileAtShutdown = 1`, cifrado BitLocker verificado con protector TPM+PIN y comprobación de **aleatorización MAC por red Wi-Fi** en la suite.
- [ ] **Control granular WebRTC / QUIC / HTTP3 y TLS local opcional**:
  - Bloqueo preventivo de STUN/TURN directo y QUIC UDP/443 configurable por navegador/proceso sin romper videollamadas autorizadas, además de endpoint DNS-over-TLS (`853`) / DNS-over-HTTPS (`443`) interno opcional con CA local para apps móviles o navegadores en LAN.

**Criterios de salida (4.0.0):** captura de paquetes en adaptador físico (`pcap`/Monitor de red) demostrando cero tramas salientes DNS, NTP ni NCSI en claro fuera de Tor con WFP activo; auditoría anti-forense sin `hiberfil.sys` ni fugas RAM en disco.

---

## 5.0.0 — Fortaleza Autónoma Máxima: Arti (Rust), Vanguards y Pasarela Hyper-V tipo Whonix (major)

Culminación arquitectónica orientada a resistir incluso compromisos en espacio de usuario del sistema anfitrión, con seguridad de memoria, compartimentación física/virtual y autonomía total sin nube.

- [ ] **Motor Tor moderno en Rust (`Arti`) + protección `vanguards`**:
  - Migración modular de `tor.exe` (C) hacia **Arti** (implementación oficial en Rust memory-safe del Tor Project) con aislamiento nativo de circuitos por flujo/aplicación y protección de capa `vanguards` contra ataques de descubrimiento de guard/middle relays y ataques Sybil temporales.
- [ ] **Pasarela compartimentada Hyper-V / WSL2 estilo Whonix (`Fortress-Gateway VM`)**:
  - Despliegue automatizado de una micro-VM pasarela Linux dedicada que concentra Tor/Arti + `nftables` + AdGuard Home + puente DoH/ODoH.
  - La máquina de trabajo Windows se conecta únicamente a un switch virtual interno sin puerta de enlace directa al router físico: aunque un atacante o navegador comprometido consiga saltarse reglas locales en Windows, **físicamente no tiene ruta a Internet fuera de la VM pasarela Tor**.
- [ ] **Perfil Amnésico RAM-Only (`Amnesic Profile`)**:
  - Capacidad de arrancar todos los componentes de estado (cachés, `checked_domains`, `ai_quarantine`, configuración viva, logs efímeros) dentro de un volumen RAM cifrado temporal con **cero escrituras en SSD/NVMe** y destrucción criptográfica de claves efímeras al apagar el equipo.
- [ ] **Aislamiento eBPF / LSM en Linux + Centinela IA Local Federado (Zero-Cloud)**:
  - En Linux, filtro `eBPF` por *cgroup/UID* impidiendo exfiltración encubierta por DNS/DoH/ICMP incluso para binarios manipulados.
  - Motor DGA y de detección de balizas C2 basado en inferencia local cuantizada (ONNX / Ollama loopback, < 300 MB RAM) y correlación de entropía/n-gramas sin enviar nunca metadatos ni hashes fuera de la máquina.
- [ ] **Certificación Integral v5.0 (60+ comprobaciones + Auditoría Independiente)**:
  - Suite completa de verificación en vivo cubriendo aislamiento Hyper-V, políticas WFP en kernel, Arti/vanguards, ODoH, SPKI pinning, rotación MAC, tiempo anónimo, ausencia de escrituras en disco e integridad HMAC-AllSigned.

**Criterios de salida (5.0.0):** demostración reproducible de resistencia ante bypass desde proceso de usuario no privilegiado y desde navegador comprometido bajo compartimentación Hyper-V + WFP; memoria cero-disco en modo amnésico verificada; 0 llamadas salientes en claro ni dependencias cloud obligatorias; suite **60/60** en verde en Windows y Linux.

---

## Ideas evaluadas y descartadas (o acotadas por diseño)

- **Bloquear QUIC (`443/UDP`) de forma global sin distinción de proceso/IP**: degrada YouTube, HTTP/3 y videollamadas legítimas. En `2.2.x` bloqueamos **`443/UDP` solo hacia IPs DoH públicas conocidas** y `853/UDP` (DoQ); el control selectivo por aplicación llega en la `4.0.0`.
- **Doble VPN comercial sobre Tor sin compartimentación**: añade latencia y superficie de confianza centralizada sin mejorar el anonimato frente al circuito Tor de 3 saltos.
- **Manipular DLL protegidas del sistema (`ServiceDll` / `ipnathlp.dll.disabled`)**: viola los principios de [SECURITY.md](../SECURITY.md) y provoca roturas tras Windows Update. El arbitraje del puerto `53` se hace exclusivamente vía configuración nativa (`IcsDnsEnabled = 0`) o compartimentación WFP/Hyper-V.
