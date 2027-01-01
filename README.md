# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Versión actual: 3.0.0** — Ordenado **de lo más básico (3 clics, sin saber informática) hasta lo más profundo** (Arquitectura de 6 capas, Snort IDS 76 reglas, Fortress XDR Local v4.5.2 con 4 ONNX + LLM 8B y Roadmap de 5 Proyectos / 28 RFC Issues). **174 pruebas automatizadas** y **29/29 comprobaciones en vivo**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Reglas%20Locales-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

---

## 🟢 Nivel 1 — Básico: Empieza en 3 Clics (Sin Saber Informática)

### ¿Qué hace este proyecto en palabras sencillas?
1. **Quita publicidad, rastreadores y páginas maliciosas** en todo tu ordenador (navegadores y programas).
2. **Oculta a tu operadora de Internet qué webs visitas**, enviando las consultas DNS cifradas por Tor sin ralentizar tus vídeos, juegos ni descargas.
3. **Se vigila y repara solo**, y puedes comprobarlo o desinstalarlo en cualquier momento con un doble clic.

### Instalación súper sencilla (3 pasos con ratón, cero comandos)

1. **Descarga el paquete:** entra en **[Releases (Última versión v3.0.0)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)** y haz clic en `fortress-v3.0.0.zip` (o pulsa el botón verde **`Code` → `Download ZIP`** arriba).
2. **Descomprime la carpeta:** haz clic derecho sobre el archivo ZIP → **`Extraer todo...`** → pulsa **`Extraer`**.
3. **Haz doble clic en [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd):** cuando Windows pregunte si permites hacer cambios, pulsa **`Sí`** y espera unos minutos.

> [!TIP]
> **¿No has usado nunca GitHub ni PowerShell?** Lee la **[Guía de Instalación Fácil paso a paso](docs/INSTALACION-FACIL.md)** o abre [`LEEME-PRIMERO.txt`](LEEME-PRIMERO.txt). El instalador descarga todo desde páginas oficiales verificando firma digital y SHA-256, crea tu panel en `http://127.0.0.1:3000` y guarda tu contraseña de forma segura en `C:\AdGuardHome\PANEL-CREDENCIALES.txt`. **Snort y Fortress XDR son opcionales** (si dices que no, funciona todo igual).

### Tus 5 botones de 1 clic (sin consola)

| Archivo | Qué hace con un doble clic |
| :--- | :--- |
| **[`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)** | Instala y configura todo automáticamente desde cero |
| **[`COMPROBAR.cmd`](COMPROBAR.cmd)** | Revisa que la fortaleza esté 100 % activa (**29/29 OK**) |
| **[`DESINSTALAR.cmd`](DESINSTALAR.cmd)** | Deshace todos los cambios y deja Windows exactamente como estaba |
| **[`COMPROBAR_SNORT.cmd`](COMPROBAR_SNORT.cmd)** | Verifica el detector de intrusos Snort IDS (solo si lo activaste) |
| **[`GESTOR_SNORT.cmd`](GESTOR_SNORT.cmd)** | Abre un menú sencillo de 12 opciones para gestionar Snort |

### Compatibilidad Windows y Red (automática)

Funciona en **Windows 10 y Windows 11 (64 bits)** por **Wi-Fi o cable Ethernet**. El instalador detecta solo tu edición de Windows y aplica únicamente lo compatible:

| Edición | Perfil aplicado | Qué activa automáticamente |
| :--- | :--- | :--- |
| **Home** | Básico | Núcleo completo DNS + Tor + Unbound + firewall + failsafe + watchdog + analizador |
| **Pro** | Avanzado | Todo lo de Home + registro de firewall/DNS, auditoría Defender (ASR/NP/CFA), App Control, BitLocker e Hyper-V/Sandbox |
| **Education** | Educación | Todo lo de Pro + AppLocker, Credential Guard y Application Guard (lectura) |
| **Enterprise** | Empresa | Todo lo de Education + informe consolidado `edition-hardening.report.json` |

Detalles en [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.md) y [docs/DNS-ALL-INTERFACES-2026-11-28.md](docs/DNS-ALL-INTERFACES-2026-11-28.md).

### 🆘 ¿Y si algo falla o me quedo sin Internet?
1. **Diagnóstico rápido:** ejecuta `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`.
2. **Volver atrás en 10 segundos:** haz doble clic en [`DESINSTALAR.cmd`](DESINSTALAR.cmd) (y `revert_snort.ps1` si activaste Snort).
3. **Redes de universidad, hoteles o VPN:** revisa [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) y [docs/LIMITS.md](docs/LIMITS.md).

---

## 🟡 Nivel 2 — Intermedio: Perfiles DNS, Privacidad y Comprobación

### Despliegue avanzado por PowerShell (Administrador)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. Fortaleza DNS (perfiles: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Opcional) Resolutor recursivo propio Unbound (perfil privacy, cero terceros)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Opcional) Snort IDS pasivo (76 reglas + alertas DPAPI vía Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Opcional) Fortress XDR Local (4 ONNX + LLM 8B bajo demanda + Sysmon + JA4)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Para **Linux y Docker** endurecido (`read_only`, `cap_drop: ALL`, `nftables` IPv4/IPv6): consulta [docs/LINUX.md](docs/LINUX.md).

### Privacidad del Centinela: `AI_MODE`

| Modo | Qué sale del equipo | Motor principal | Uso recomendado |
| :--- | :--- | :--- | :--- |
| `off` | **Nada** | 18 señales locales heurísticas | Máxima simplicidad sin XDR |
| `local` | **Nada** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Local (4 ONNX + 8B LLM)** | **Máxima protección + cero nube** |
| `aggregate` *(defecto)* | Solo hash HMAC con sal + métricas | Heurísticas + puente local XDR si activo | Uso diario equilibrado |
| `full` | Dominio completo (vía Tor `AI_USE_TOR=1`) | Análisis profundo en depuración | Solo pruebas controladas |

### Comprobación en vivo y 174 tests automatizados

```powershell
# Diagnóstico integral en vivo (29 comprobaciones, autoelevación UAC)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Analizador en tiempo real (una pasada manual; corre cada minuto)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Suites automatizadas del repositorio (174 pruebas)
npm test                   # 140 pruebas de núcleo, puente DoH, watchdog y regresiones
npm run test:ai            # 11 pruebas IA DNS (18 features, baseline, feedback, guard)
npm run test:admin         # 3 pruebas elevadas de ACL y health en Windows
npm run test:xdr           # 20 pruebas pytest de Fortress XDR v4.5.2
npm run lint:ps            # 71 scripts .ps1 con sintaxis válida y BOM UTF-8
npm run validate:config    # Invariantes YAML + privacidad + anti-fuga
```

Pruebas negativas independientes (*Zero-Trust* contra `8.8.8.8`/`853`, `dnssec-failed.org`, salida Tor real, `alert.ids` y SHA-256) en [docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.md).

---

## 🟠 Nivel 3 — Avanzado: Arquitectura de 6 Capas y Snort IDS (76 Reglas)

> 📖 Diseño formal, perfiles DNS e invariantes fail-closed en [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) y en la [Wiki Oficial](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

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

### Pilares Técnicos Verificados

| Capa | Componentes | Garantías verificadas |
| :--- | :--- | :--- |
| **🧅 Plano DNS Blindado** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 perfiles (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), rotación `IsolateSOCKSAuth`, `CookieAuthentication 1`, bloqueo WFP de DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IPs DoH `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 señales locales (DGA, phishing/homoglifos, tunneling TXT/NXDOMAIN, Fast-Flux, beaconing), caché HMAC con sal, allowlist respetada en triage, redacción estricta fuera de `AI_MODE=full` y cuarentena atómica con rollback. |
| **🔎 Snort IDS Perimetral** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 reglas locales ASCII** validadas con `snort -T` (DoH bypass TCP/UDP/SNI, DNS tunneling, fugas `.onion`, C2 Cobalt Strike/Sliver/IRC, movimiento lateral WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` anti-ruido, ACL por ámbitos y alertas `ntfy` DPAPI vía Tor fail-closed. |
| **🐕 Autorreparación y ACL** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Watchdog v3.1 escalonado, failsafe fail-closed por defecto, analizador cada 60 s, arbitraje limpio puerto 53 (`IcsDnsEnabled=0`), purga automática de ACEs residuales (`S-1-5-21-...`), cierre LLMNR/NetBIOS/WPAD/SMBv1 y manifiesto SHA-256 + Authenticode. |

> [!IMPORTANT]
> **Dos releases compatibles para Snort IDS:** El núcleo DNS + XDR se publica aquí con **76 reglas integradas**; **Snort IDS** también cuenta con repositorio propio ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) para instalaciones autónomas sin AdGuard/Tor. Guía completa en [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.md).

### ⚠️ Riesgos Conocidos y Limitaciones Operativas

1. **GoodbyeDPI (`WinDivert`) y anticheats/EDRs:** algunos antitrampas de kernel (*Vanguard*, *EAC*, *BattlEye*) pueden entrar en conflicto con `WinDivert64.sys`; puedes detener `GoodbyeDPI` sin perder el DNS por Tor ni Fortress XDR.
2. **Latencia fría en Tor:** el primer miss de caché sobre 3 saltos tarda `200–800 ms`; la caché optimista de 32 MB en RAM absorbe las repeticiones en **0 ms**.
3. **TLDs de alto riesgo:** `.zip`, `.mov`, `.country`, etc. se bloquean por defecto; añade excepciones puntuales (`@@||ejemplo.zip^`) en AdGuard si necesitas alguno.

---

## 🔴 Nivel 4 — Profundo: Fortress XDR Local v4.5.2, Modelo STRIDE y 5 Proyectos (`v3.1 → v5.0`)

### 🧬 Fortress XDR Local (v4.5.2 — 100 % Offline)

El directorio [`fortress-xdr/`](fortress-xdr/README.txt) incluye el código fuente íntegro del motor XDR local sin dependencias de la nube (los modelos `.onnx`/`.gguf` y bases SQLite se entrenan o descargan localmente en `C:\FortressXDR\` y nunca se suben al repositorio):

- **Motores y sensores nativos:** API loopback `127.0.0.1:18443` (Bearer 256-bit), **4 motores ONNX** (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) con verificación SHA-256 fail-closed (`xdr_integrity.py`), **400 reglas Sigma**, **YARA lazy** (TTL 120 s), lector **Sysmon nativo `wevtapi.dll`** (cero subprocesos PowerShell), **JA4 en streaming** (`tshark`), detector **DNS Bypass** (Sysmon 3 vs 22 + caché `Dnscache`), **Memscan RWX HVCI** y **Grafo Temporal** anti-FP.
- **LLM 8B bajo demanda y Red Team verificado:** `Foundation-Sec-8B-Instruct-Q4_K_M.gguf` con consenso **Abogado del Diablo**, limpieza de huérfanos y **0 MiB VRAM en reposo** (~15–85 MB RAM). Métricas Red Team reales: **`0/520` FP**, `98,64 %` DGA (`100 %` diccionario), `100 %` tunneling/phishing/bypass y `20/20` Kill Chains. Opera en **`DRY_RUN=1`** por defecto.

### 🗺️ 5 Proyectos Especializados y 28 RFC Issues (`#6`–`#33`)

La hoja de ruta de investigación profunda (`v3.1 → v5.0`) se divide en **5 Proyectos temáticos**, **5 Milestones** y **28 RFC Issues técnicos**:

| Proyecto | Enfoque de investigación profunda | Issues RFC |
| :--- | :--- | :---: |
| **1. IA Local y Fortress XDR Next-Gen** | GNN GraphSAGE ONNX, 4 adaptadores QLoRA GGUF, entrenamiento adversarial + Conformal Prediction, Active Learning + RAG vectorial, ETW-TI/Sleep Mask y auto-respuesta reversible | `#6`–`#11`, `#23`, `#32` |
| **2. Servidor DNS, Privacidad y Criptografía** | Sharding multi-DoH HMAC, **ODoH (RFC 9230)** sobre Tor, pinning **SPKI + Post-Cuántico `X25519MLKEM768` (RFC 10024)**, anti-rebinding, SMHNR + Event Log, Portal Cautivo, ECH y Decoy v2 | `#12`–`#19` |
| **3. Snort IDS, Suricata JA4 y NIDS Next-Gen** | Suite PCAP offline en CI, pipeline bidireccional Snort↔XDR↔AdGuard, actualizador ET Open vía Tor, **Snort 3 Win64 Npcap** y **Suricata 7/8 + JA4 nativo + EVE JSON** | `#20`–`#24` |
| **4. Kernel WFP, Arti Rust, Anti-Forense y Hyper-V** | Killswitch WFP `default-deny`, **Arti (Rust) + Vanguards + CGO**, hora anónima NTS/`sdwdate` + NCSI pasivo + sin `hiberfil.sys` y pasarela Hyper-V Whonix + modo amnésico RAM-only | `#25`–`#28` |
| **5. Supply Chain, AllSigned, Linux/OpenWrt y Calidad** | `NT SERVICE`, PowerShell `AllSigned` (TPM) + manifiesto HMAC-DPAPI, SBOM CycloneDX + ZIP reproducible + OpenSSF Scorecard ≥ 9.0, fuzzing, Dashboard `127.0.0.1` + Prometheus y Linux `systemd`/eBPF/VLAN | `#29`–`#33` |

Para crear y vincular automáticamente los **5 Proyectos** en la pestaña **Projects** de GitHub:

```powershell
gh auth refresh -s project,read:project
powershell.exe -ExecutionPolicy Bypass -File tools\sync-github-project.ps1
```

Detalle completo en [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.md), [docs/THREAT-MODEL.md](docs/THREAT-MODEL.md) y [Issues RFC](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues).

---

## 📁 Estructura del Repositorio

```text
adguardhome-tor-dns-fortress/
├── INSTALAR-TODO.cmd / COMPROBAR.cmd / DESINSTALAR.cmd / LEEME-PRIMERO.txt  # Nivel 1: 1 clic
├── COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd / verify_snort.ps1 / revert_snort.ps1
├── config/                     # Plantillas AdGuard, Tor, Unbound, Snort (76 reglas), PSL y .env.example
├── scripts/                    # Instalador, puente DoH/Tor, AI DNS Sentinel (5 módulos), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Motor XDR Local v4.5.2 (14 módulos Python, Sysmon XML, training ONNX/QLoRA, Red Team, 20 tests)
├── launchers/                  # Lanzadores silenciosos .vbs sin búsqueda insegura en PATH
├── extras/snort/               # Wrappers, reglas sincronizadas y filtros event_filter (threshold.append)
├── tests/                      # 140 tests guard + 11 IA + 3 admin + fixtures PowerShell
├── tools/                      # Validadores CI (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Contenedores endurecidos Linux (read_only, cap_drop ALL, loopback only)
├── docs/                       # Instalación fácil, Arquitectura, Threat Model STRIDE, Roadmap v5.0, Límites (12 idiomas)
├── .github/                    # CI 7 jobs, CodeQL v4 (JS + Python), Release SLSA, plantillas Issue/PR/RFC
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Wiki Oficial y Documentación Completa (12 Idiomas, Orden Progresivo)

| Nivel | Documento en Repo | Página en la Wiki | Contenido |
| :---: | :--- | :--- | :--- |
| 🟢 1 | [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.md) | [Guía de Instalación 1-Click](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Instalación súper sencilla paso a paso para principiantes |
| 🟢 1 | [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.md) | [Solución Puerto 53 Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Compatibilidad Windows Home/Pro/Ent y arbitraje puerto 53 |
| 🟡 2 | [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) | [Runbook y Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Recuperación, campus/VPN, portales cautivos y soporte diario |
| 🟡 2 | [docs/ANALYZER.md](docs/ANALYZER.md) | [Hardening de Navegadores y OS](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas) | Analizador 1 min, ECH, DoH desactivado y protocolos LAN |
| 🟠 3 | [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | [Arquitectura y Flujo de Datos](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | Topología de 6 capas, perfiles DNS, XDR y anti-manipulación |
| 🟠 3 | [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.md) | [Snort IDS Nativo Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 reglas, Npcap + WinDivert, DPAPI/Tor `ntfy` y gestor |
| 🟠 3 | [docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.md) | [Centinela AI y Tráfico Señuelo](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 18 señales IA DNS, Decoy CSPRNG y pruebas destructivas |
| 🔴 4 | [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Local e IA](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, LLM 8B, Sysmon `wevtapi.dll`, JA4, DNS Bypass y Memscan |
| 🔴 4 | [docs/THREAT-MODEL.md](docs/THREAT-MODEL.md) | [Verificación Cero Confianza](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | Matriz STRIDE/LINDDUN, activos críticos y límites reales |
| 🔴 4 | [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.md) | [Roadmap, Investigación y Proyectos](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 5 Proyectos temáticos, 28 RFC Issues (`#6`–`#33`) y 5 Milestones |
| 🔴 4 | [docs/LIMITS.md](docs/LIMITS.md) | [Benchmarks y Rendimiento](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Límites transparentes, 0 ms caché y 0 MiB VRAM en reposo |

---

## 💚 Apoyar el Proyecto y Licencia

Proyecto 100 % open source bajo [Licencia MIT](LICENSE). Si te resulta útil, puedes apoyarlo directamente en **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Autor:** [@jpscalero](https://github.com/jpscalero)
- **Políticas:** [CHANGELOG.md](CHANGELOG.md) · [AUDITORIA.md](AUDITORIA.md) · [SECURITY.md](SECURITY.md) · [CONTRIBUTING.md](CONTRIBUTING.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
