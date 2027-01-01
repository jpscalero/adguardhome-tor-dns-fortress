# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Versión actual: 3.0.0** — Plataforma unificada de **Privacidad DNS, Evasión Anti-Censura, IA/XDR 100 % Local y NIDS Perimetral** para Windows 11/10 (con perfil Linux/Docker): AdGuard Home + Tor SOCKS5/DNSPort + Unbound Recursivo + GoodbyeDPI + **AI DNS Sentinel (18 señales + baseline + feedback)** + **Fortress XDR Local v4.5.2 (4 modelos ONNX + LLM 8B bajo demanda + Sysmon nativo `wevtapi.dll` + JA4 streaming + DNS Bypass + Memscan HVCI + Grafo Kill-Chain)** + **Snort IDS (76 reglas)** + Self-Healing Watchdog v3.1. **174 pruebas automatizadas** (`140` guard + `11` IA + `3` admin + `20` pytest XDR) y **29/29 comprobaciones en vivo**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Reglas%20Locales-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

> [!TIP]
> 🔰 **¿Primera vez aquí?** Sigue la **[Guía de instalación fácil](docs/INSTALACION-FACIL.md)** o haz doble clic en [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): descarga AdGuard Home, Tor Expert Bundle y GoodbyeDPI verificando SHA-256 y Authenticode, crea tu usuario del panel sin exponer contraseñas en CLI y deja toda la fortaleza operativa en un paso.

> [!IMPORTANT]
> **Dos releases compatibles para Snort IDS:** El núcleo DNS + XDR se publica aquí; **Snort IDS** dispone además de repositorio propio ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) para despliegues autónomos. En este repositorio Snort queda integrado con **76 reglas verificadas**, notificaciones `ntfy` cifradas con DPAPI vía Tor y correlación directa con **Fortress XDR**.

---

## 🏛️ Arquitectura de 6 Capas (v3.0.0)

> 📖 Diseño formal, invariantes fail-closed y flujos completos en [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) y en la [Wiki Oficial](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

```mermaid
flowchart TD
    subgraph Host ["💻 Estación Windows 11 / 10 (Zero-Leak Loopback)"]
        Apps["🌐 Navegadores + Aplicaciones<br/>(DoH nativo/WebRTC bloqueados)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>Ruido CSPRNG + Jitter"]
        Apps -->|UDP/TCP 53 0ms caché| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 Capa IA DNS + Fortress XDR v4.5.2 (100% Local)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 features · Baseline · Feedback HMAC"]
            XDR["🧬 Fortress XDR API (127.0.0.1:18443)<br/>4 ONNX (DGA/Tunnel/PE/Behavior) · 400 Sigma · YARA lazy"]
            Sensors["📡 Sensores Nativos en Vivo<br/>Sysmon wevtapi.dll · JA4 tshark streaming<br/>DNS Bypass (ID 3 vs 22) · Memscan RWX HVCI"]
            Graph["🕸️ Grafo Temporal + LLM 8B Bajo Demanda<br/>Foundation-Sec-8B + Abogado del Diablo (0 MiB VRAM reposo)"]
            Sentinel <-->|Bearer Token| XDR
            Sensors --> XDR
            XDR --> Graph
        end

        subgraph Ops_Layer ["🐕 Resiliencia y NIDS Perimetral"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Analizador 1 min + Guardián 10 min"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 reglas)<br/>DoH Bypass · Tunneling · C2 · Lateral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Supervisa y Repara| AGH
        Watchdog -.->|Supervisa y Repara| Snort
    end

    subgraph Transport ["🧅 Anonimato y Evasión DPI"]
        Bridge["🔌 Puente DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Unbound Recursivo (127.0.0.1:5335)<br/>Perfil privacy · QNAME Min · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Segmentación TCP · Ofuscación SNI"]
    end

    subgraph External ["🌍 Internet / Red Tor"]
        Resolvers["🔒 Quad9 Primario + Cloudflare Respaldo (DoH)<br/>+ Servidores Raíz DNSSEC (perfil privacy)"]
        Onion["🧅 Servicios Ocultos .onion"]
    end

    AGH -->|Perfil tor| Bridge
    AGH -->|Perfil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Alertas DPAPI vía Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

---

## ✨ Pilares Técnicos de v3.0.0

| Capa | Componentes | Garantías verificadas |
| :--- | :--- | :--- |
| **🧅 Plano DNS Blindado** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 perfiles (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), rotación `IsolateSOCKSAuth`, `CookieAuthentication 1`, bloqueo WFP de DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IPs DoH `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 señales locales (DGA, phishing/homoglifos, tunneling TXT/NXDOMAIN, Fast-Flux, beaconing), caché HMAC con sal, allowlist respetada en triage, redacción estricta fuera de `AI_MODE=full` y cuarentena atómica con rollback. |
| **🧬 Fortress XDR Local v4.5.2** | `fortress-xdr/src/*.py`, `sysmon-fortress.xml` | API loopback `127.0.0.1:18443` con Bearer 256-bit, **4 motores ONNX**, **400 reglas Sigma**, **YARA lazy** (TTL 120 s), lector **Sysmon nativo `wevtapi.dll`** (cero subprocesos PowerShell), **JA4 streaming** (`tshark`), detector **DNS Bypass** (Sysmon 3 vs 22 + caché `Dnscache`), **Memscan RWX** compatible HVCI, **Grafo Temporal** anti-FP y **LLM 8B bajo demanda** con consenso **Abogado del Diablo**, limpieza automática de huérfanos y **0 MiB VRAM en reposo**. |
| **🔎 Snort IDS Perimetral** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 reglas locales ASCII** validadas con `snort -T` (DoH bypass TCP/UDP/SNI, DNS tunneling, fugas `.onion`, C2 Cobalt Strike/Sliver/IRC, movimiento lateral WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` anti-ruido, ACL por ámbitos y alertas `ntfy` DPAPI vía Tor fail-closed. |
| **🐕 Autorreparación y Hardening** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Watchdog v3.1 escalonado, failsafe fail-closed por defecto, analizador cada 60 s, arbitraje seguro puerto 53 (`IcsDnsEnabled=0`), purga automática de ACEs residuales (`S-1-5-21-...`), cierre LLMNR/NetBIOS/WPAD/SMBv1, manifiesto SHA-256 + Authenticode y perfiles por edición de Windows. |
| **🔬 Calidad, CI y Supply Chain** | `.github/workflows/*.yml`, `tests/`, `tools/` | **174 tests automatizados**, CI 7/7 (Windows PS 5.1 + Ubuntu Node + Config + Release Archive + `gitleaks` historial completo + Docs/12 idiomas/Mermaid/links), **CodeQL v4 (JavaScript + Python)** y Releases con **SLSA Build Provenance**. |

---

## 🚀 Despliegue Rápido (Windows 11 / 10)

### Opción A — Instalación automática en 1 doble clic (recomendada)

1. Descarga el paquete verificado desde [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (o `git clone`).
2. Descomprime y haz doble clic en [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd).
3. El asistente descarga componentes verificando **SHA-256 + Authenticode**, configura AdGuard Home por API sin exponer contraseñas en CLI (`PANEL-CREDENCIALES.txt` nace con ACL restringida), despliega la fortaleza y pregunta si deseas integrar Snort IDS.

### Opción B — Despliegue avanzado por PowerShell (Administrador)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. Fortaleza DNS (perfiles: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Opcional) Resolutor recursivo propio Unbound (perfil privacy)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Opcional) Snort IDS pasivo (76 reglas + ntfy DPAPI vía Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Opcional) Fortress XDR Local (Sysmon + ONNX + JA4 + API 18443)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Para Linux (Docker endurecido `read_only` + `nftables` anti-fuga IPv4/IPv6): consulta [docs/LINUX.md](docs/LINUX.md).

---

## 🧬 Fortress XDR Local (v4.5.2)

El directorio [`fortress-xdr/`](fortress-xdr/README.txt) incluye el código fuente íntegro del motor XDR local sin dependencias de la nube (los modelos binarios `.onnx`/`.gguf` y bases SQLite se entrenan o descargan localmente en `C:\FortressXDR\` mediante los scripts de `fortress-xdr/training/` y `xdr_intel_updater.py`, nunca se suben al repositorio):

- **Latencia y recursos en producción verificados:** daemon ~15–85 MB RAM en reposo, inferencia ONNX < 10 ms en CPU, **0 MiB VRAM en reposo** (el LLM `Foundation-Sec-8B` solo carga bajo demanda cuando un evento supera `LLM_MIN_CPU_SCORE` o dispara una Kill Chain, y se descarga automáticamente tras 60 s de inactividad con limpieza de procesos huérfanos).
- **Red Team verificado (LLM real):** `0/520` falsos positivos, `98,64 %` detección DGA (`100 %` diccionario), `100 %` DNS tunneling, `100 %` phishing, `100 %` DNS Bypass, `20/20` Kill Chains y `20/20` consenso con Abogado del Diablo.
- **Modo seguro por defecto (`DRY_RUN=1`):** audita, correlaciona y genera alertas e incidentes sin bloquear procesos críticos ni romper la conectividad DNS.
- **Integridad fail-closed:** `xdr_integrity.py` verifica el SHA-256 de cada modelo `.onnx` y `.gguf` contra el manifiesto antes de cargarlos.

---

## 🔎 Snort 2.9.20 Win64 IDS (76 Reglas Locales)

Integración pasiva vía **Npcap** coexistiendo con `WinDivert` (GoodbyeDPI) sin tocar el puerto `53`. En `v3.0.0` el conjunto de [`config/local.rules`](config/local.rules) crece de **56 a 76 reglas verificadas** con `snort -T`:

- **Anti-fuga DNS/DoT/DoQ/DoH (`1000050`–`1000051`, `1000080`, `1000113`–`1000120`):** detecta fugas UDP/TCP `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **DoH directo TCP/UDP `443`** a Cloudflare/Google/Quad9/OpenDNS, SNI DoH público, consultas DNS UDP sobredimensionadas (`dsize:>200`, tunneling) y fuga `.onion` fuera de Tor.
- **C2, Backdoors y Movimiento Lateral (`1000020`–`1000040`, `1000090`–`1000104`, `1000121`–`1000127`):** escaneos Nmap (SYN/FIN/XMAS/NULL/Payload), fuerza bruta SSH/RDP/SMB, puertos C2 clásicos y modernos (`1337, 4444, 4443, 50050, 50051, 8444, 9999, 31337`), IRC C2 (`NICK/JOIN/PRIVMSG`), WinRM (`5985/5986`), WMI/RPC (`135`) y Kerberos/LDAP (`88/389/636`).
- **LOLBins, Descargas Peligrosas y LAN (`1000060`–`1000072`, `1000105`–`1000112`, `1000128`–`1000133`):** mDNS/LLMNR/NBT-NS, ataques WPAD (`/wpad.dat`), User-Agents `curl`/`wget`/`PowerShell`/`CertUtil`/`BITS`/`python-requests`/`Go-http-client`, descargas HTTP `.exe`/`.ps1`/`.bat`/`.dll`/`.msi`/`.hta`/`.vbs` y ráfagas NTP (`:123`).

Detalles completos, gestor interactivo (`GESTOR_SNORT.cmd`), validación (`COMPROBAR_SNORT.cmd`) y reversión (`revert_snort.ps1`) en [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.md).

---

## 🪟 Compatibilidad por Edición de Windows y Red

| Edición | Perfil aplicado | Cobertura automática |
| :--- | :--- | :--- |
| **Home** | Básico | Núcleo DNS/Tor/Unbound/firewall/failsafe/watchdog/analizador |
| **Pro** | Avanzado | Todo lo de Home + firewall/DNS Client logging, auditoría Defender (ASR/NP/CFA), App Control, BitLocker e Hyper-V/Sandbox |
| **Education** | Educación | Todo lo de Pro + AppLocker, Credential Guard y Application Guard (lectura) |
| **Enterprise** | Empresa | Todo lo de Education + informe consolidado `edition-hardening.report.json` |

Funciona por **Ethernet, Wi-Fi y adaptadores virtuales**: todos los adaptadores no-loopback con IP fijan IPv4 `127.0.0.1` (y `::1` cuando la pila IPv6 está activa). Consulta [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.md) y [docs/DNS-ALL-INTERFACES-2026-11-28.md](docs/DNS-ALL-INTERFACES-2026-11-28.md).

---

## 🧪 Comprobación, Diagnóstico y Suite de Tests

```powershell
# Diagnóstico integral en vivo (29 comprobaciones, autoelevación UAC)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Diagnóstico de Snort IDS y gestor de 12 opciones
.\COMPROBAR_SNORT.cmd
.\GESTOR_SNORT.cmd

# Analizador en tiempo real (una pasada manual)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Suites automatizadas del repositorio (174 pruebas)
npm test                   # 140 pruebas de núcleo, puente DoH, watchdog y regresiones
npm run test:ai            # 11 pruebas IA DNS (features, baseline, feedback, guard)
npm run test:admin         # 3 pruebas elevadas de ACL y health en Windows
npm run test:xdr           # 20 pruebas pytest de Fortress XDR v4.5.2
npm run lint:ps            # 71 scripts .ps1 con sintaxis válida y BOM UTF-8
npm run validate:config    # Invariantes YAML + privacidad + anti-fuga
```

Pruebas independientes negativas (*Zero-Trust* contra `8.8.8.8`/`853`, `dnssec-failed.org`, salida Tor real, `alert.ids` e integridad SHA-256) en [docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.md).

---

## 🔒 Privacidad del Centinela: `AI_MODE`

| Modo | Qué sale del equipo | Motor principal | Uso recomendado |
| :--- | :--- | :--- | :--- |
| `off` | **Nada** | Heurísticas locales + 18 features | Privacidad absoluta sin XDR |
| `local` | **Nada** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Local (4 ONNX + 8B LLM)** | **Máxima protección + cero nube** |
| `aggregate` *(defecto)* | Solo hash HMAC con sal + métricas estadísticas | Heurísticas + XDR local si activo | Uso diario equilibrado |
| `full` | Dominio completo (vía Tor si `AI_USE_TOR=1`) | Análisis profundo bajo depuración | Solo pruebas controladas |

---

## 🗺️ Roadmap Maestro e Investigación Profunda (`v3.1 → v5.0`)

La investigación profunda de evolución del proyecto está organizada en **5 Milestones** y **28 RFC Issues técnicos (`#6`–`#33`)** en GitHub cubriendo 6 ejes:

- **IA y Fortress XDR (`area:ai-xdr`, `#6`–`#11`):** GNN GraphSAGE ONNX sobre el grafo temporal, 4 adaptadores QLoRA GGUF firmados, entrenamiento adversarial + Conformal Prediction, Active Learning + RAG vectorial local, detección avanzada de inyección (Sleep Mask / NTDLL) y auto-respuesta gradual reversible.
- **Servidor DNS y Criptografía (`area:dns-privacy`, `#12`–`#19`):** Sharding multi-DoH HMAC con circuitos Tor disjuntos, **ODoH (RFC 9230)** sobre Tor, pinning **SPKI + TLS Post-Cuántico `X25519MLKEM768` (RFC 10024)**, anti-rebinding en puente DoH, cierre SMHNR + vigilancia Event Log 4946–4948, Portal Cautivo con auto-cierre duro, ECH end-to-end y señuelo DNS 2.ª generación.
- **Snort IDS y NIDS Next-Gen (`area:snort-ids`, `#20`–`#24`):** Batería PCAP offline para las 76+ reglas, **Snort 3 Win64 Npcap**, **Suricata 7/8 (Linux/Gateway) con JA4 nativo + EVE JSON → XDR**, correlación bidireccional Snort ↔ XDR ↔ AdGuard y actualizador de feeds comunitarios vía Tor con `snort -T` fail-closed.
- **Kernel, Anti-Forense y Compartimentación (`area:kernel-hardening`, `#25`–`#28`):** Killswitch WFP `default-deny`, motor **Arti (Rust) + Vanguards + CGO**, hora anónima NTS/`sdwdate` + NCSI pasivo + sin `hiberfil.sys`, y pasarela Hyper-V tipo Whonix + perfil amnésico RAM-only.
- **Supply Chain y Observabilidad (`area:supply-chain` / `area:observability`, `#29`–`#33`):** Cuentas `NT SERVICE`, PowerShell `AllSigned` + manifiesto HMAC-DPAPI, SBOM CycloneDX + builds reproducibles + OpenSSF Scorecard ≥ 9.0, fuzzing continuo DNS/SOCKS5/XDR, Dashboard Web loopback `127.0.0.1` + Prometheus y paridad Linux `systemd` + eBPF + OpenWrt VLAN.

Consulta el detalle completo en [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.md), los [Issues RFC](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) y la página Wiki [Roadmap, Investigación y Proyectos](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos). Para sincronizar el tablero GitHub Projects v2 con los 28 issues tras autorizar `gh auth refresh -s project,read:project`, usa `tools/sync-github-project.ps1`.

---

## ⚠️ Riesgos Conocidos y Limitaciones Operativas

1. **GoodbyeDPI (`WinDivert`) y anticheats/EDRs:** algunos antitrampas de kernel (*Vanguard*, *EAC*, *BattlEye*) pueden entrar en conflicto con `WinDivert64.sys`; puedes detener `GoodbyeDPI` sin perder el DNS por Tor ni Fortress XDR.
2. **Latencia fría en Tor:** el primer miss de caché sobre 3 saltos tarda `200–800 ms`; la caché optimista de 32 MB en RAM absorbe las repeticiones en **0 ms**.
3. **TLDs de alto riesgo:** `.zip`, `.mov`, `.country`, etc. se bloquean por defecto; añade excepciones puntuales (`@@||ejemplo.zip^`) si necesitas alguno.
4. **Redes universitarias, portales cautivos y VPNs:** revisa [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md#uso-en-universidades-centros-de-trabajo-y-con-vpn) y el mapa de límites reales en [docs/LIMITS.md](docs/LIMITS.md).

---

## 📁 Estructura del Repositorio

```text
adguardhome-tor-dns-fortress/
├── config/                     # Plantillas AdGuard, Tor, Unbound, Snort (76 reglas), PSL y .env.example
├── scripts/                    # Instalador, puente DoH/Tor, AI DNS Sentinel (5 módulos), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Motor XDR Local v4.5.2 (14 módulos Python, Sysmon XML, training ONNX/QLoRA, Red Team, 20 tests)
├── launchers/                  # Lanzadores silenciosos .vbs sin búsqueda insegura en PATH
├── extras/snort/               # Wrappers, reglas sincronizadas y filtros event_filter (threshold.append)
├── tests/                      # 140 tests guard + 11 IA + 3 admin + fixtures PowerShell
├── tools/                      # Validadores CI (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Contenedores endurecidos Linux (read_only, cap_drop ALL, loopback only)
├── docs/                       # Arquitectura, Threat Model STRIDE, Roadmap v5.0, Límites, Guías (12 idiomas)
├── .github/                    # CI 7 jobs, CodeQL v4 (JS + Python), Release SLSA, plantillas Issue/PR/RFC
├── INSTALAR-TODO.cmd           # Despliegue 1-Click verificado por SHA-256 y Authenticode
├── COMPROBAR.cmd / DESINSTALAR.cmd / COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Wiki Oficial y Documentación (12 Idiomas)

Toda la documentación enciclopédica actualizada a **v3.0.0** vive en la **[Wiki Oficial de GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

| Documento en Repo | Página en la Wiki | Contenido |
| :--- | :--- | :--- |
| [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.md) | [Guía de Instalación 1-Click](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Despliegue paso a paso para principiantes y avanzados |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | [Arquitectura y Flujo de Datos](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | Topología de 6 capas, perfiles DNS, XDR y anti-manipulación |
| [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Local e IA](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, LLM 8B, Sysmon nativo, JA4 streaming, DNS Bypass y Memscan |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.md) | [Snort IDS Nativo Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 reglas, Npcap + WinDivert, DPAPI/Tor `ntfy` y gestor |
| [docs/THREAT-MODEL.md](docs/THREAT-MODEL.md) | [Verificación Cero Confianza](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | Matriz STRIDE/LINDDUN, activos y pruebas destructivas |
| [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.md) | [Roadmap, Investigación y Proyectos](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 28 RFC Issues (`#6`–`#33`) y 5 Milestones (`v3.1` → `v5.0`) |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) | [Runbook y Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Recuperación, campus/VPN y diagnóstico forense |
| [docs/LIMITS.md](docs/LIMITS.md) | [Benchmarks y Rendimiento](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Qué protege, qué queda fuera de alcance y métricas reales |
| [docs/ANALYZER.md](docs/ANALYZER.md) | [Centinela AI y Tráfico Señuelo](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | Analizador 1 min, entropía DGA, baseline y decoy |
| [docs/WINDOWS_PORT_53_FIX.md](docs/WINDOWS_PORT_53_FIX.md) | [Solución Puerto 53 Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Neutralización reversible de `SharedAccess` / ICS |

---

## 🆘 Si Algo Falla

1. **Sin Internet tras un cambio:** `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Revisar estado y reparaciones automáticas:** `Get-Content C:\AdGuardHome\data\analyzer-state.json`
3. **Comprobar salud XDR local:** consultar `GET http://127.0.0.1:18443/v1/health` con el token Bearer de `C:\FortressXDR\config\api.token`.
4. **Volver atrás completamente:** `scripts\uninstall_fortress.ps1` (conserva datos salvo `-RemoveData`) y `revert_snort.ps1` para Snort.

---

## 💚 Apoyar el Proyecto y Licencia

Proyecto 100 % open source bajo [Licencia MIT](LICENSE). Si te resulta útil, puedes apoyarlo directamente en **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Autor:** [@jpscalero](https://github.com/jpscalero)
- **Políticas:** [CHANGELOG.md](CHANGELOG.md) · [AUDITORIA.md](AUDITORIA.md) · [SECURITY.md](SECURITY.md) · [CONTRIBUTING.md](CONTRIBUTING.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
