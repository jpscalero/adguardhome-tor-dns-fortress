# 🏛️ Arquitectura de Seguridad, Privacidad y XDR Multicapa (v3.0.0)

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Diagrama de Arquitectura y Flujo de Datos (6 Capas)

```mermaid
flowchart TD
    subgraph Host ["💻 Host Local Windows 11 / 10"]
        Apps["🌐 Navegadores + Aplicaciones<br/>(DoH propio y WebRTC desactivados)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>CSPRNG + Jitter Dinámico"]
        Apps -->|DNS UDP/TCP 53| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph LocalAI ["🧠 Defensa IA + Fortress XDR v4.5.2 (Loopback)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 features · Baseline · Feedback HMAC"]
            XDR["🧬 Fortress XDR (127.0.0.1:18443)<br/>4 ONNX · 400 Sigma · YARA lazy · SHA-256"]
            Sysmon["📡 Sysmon wevtapi.dll + JA4 tshark<br/>+ DNS Bypass (3 vs 22) + Memscan RWX"]
            Graph["🕸️ Grafo Temporal 900s + LLM 8B<br/>Foundation-Sec-8B + Abogado del Diablo"]
            Sentinel <-->|Bearer 256-bit| XDR
            Sysmon --> XDR
            XDR --> Graph
        end

        subgraph Ops ["🐕 Supervisión y NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Analizador 1 min + Guardián 10 min"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 reglas)<br/>DoH Bypass · Tunneling · C2 · Lateral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Supervisa y Repara| AGH
        Watchdog -.->|Supervisa y Repara| Snort
    end

    subgraph Anon ["🧅 Anonimato y Anti-DPI"]
        Bridge["🔌 Puente DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Unbound Recursivo (127.0.0.1:5335)<br/>Perfil privacy · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Fragmentación TCP · Ofuscación SNI"]
    end

    subgraph Net ["🌍 Red Externa"]
        Upstreams["🔒 Quad9 + Cloudflare DoH vía Tor<br/>o Servidores Raíz DNSSEC"]
        Onion["🧅 Red .onion"]
    end

    AGH -->|Perfil tor| Bridge
    AGH -->|Perfil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Alertas DPAPI vía Tor| Tor
    Tor --> Upstreams
    Tor --> Onion
    Unbound --> Upstreams
```

---

## Principios Fundamentales del Diseño

### 1. Política Zero-Leak y Fail-Closed
- **EDNS Client Subnet (ECS) desactivado** y `Refuse ANY` activo para impedir amplificación y exposición de subred.
- **Arbitraje limpio del puerto `53`:** `IcsDnsEnabled=0` neutraliza el secuestro de `SharedAccess` sin manipular DLLs firmadas de Windows.
- **Bloqueo perimetral WFP:** cierre saliente de UDP/TCP `53`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IPs DoH públicas conocidas en `443`. En `failsafe-dns.ps1` el comportamiento es *fail-closed* por defecto (`FAILSAFE_ALLOW_FAILOPEN=1` solo si el operador opta explícitamente por respaldo abierto).

### 2. Anonimización Multi-Salto y Perfiles DNS Conmutables
- **Perfil `tor` (defecto):** `Aplicación -> 127.0.0.1:53 (AdGuard) -> 127.0.0.1:5336 (doh-tor-bridge.js) -> 127.0.0.1:9050 (Tor SOCKS5) -> Quad9 primario / Cloudflare respaldo`. El puente valida TLS, elimina `User-Agent`, añade *EDNS0 Padding* RFC 8467 en bloques de 128 B y rota circuitos RFC 1929 (`IsolateSOCKSAuth`) con enfriamiento reactivo. Las consultas `.onion` van directamente a `127.0.0.1:5350`.
- **Perfil `privacy` (Unbound recursivo):** `Aplicación -> 127.0.0.1:53 -> 127.0.0.1:5335 (Unbound) -> Raíz DNS -> TLD -> Autoritativo`. Valida DNSSEC localmente, aplica *QNAME Minimisation*, filtra IPs privadas (`private-address:` anti-rebinding) y elimina cualquier resolutor intermedio de terceros.
- **Conmutación atómica:** `scripts/apply-dns-profile.ps1` reescribe únicamente el bloque `FORTRESS-UPSTREAM`, valida con `AdGuardHome.exe --check-config` y revierte automáticamente ante cualquier fallo.

### 3. Evasión Anti-DPI y Privacidad del Navegador
- **GoodbyeDPI (`WinDivert64.sys`)** fragmenta el handshake TLS inicial y ofusca el SNI frente a firewalls estatales o de ISP sin interferir con el driver Npcap de Snort.
- **`harden-browser-privacy.ps1`** desactiva el DoH embebido de Chrome, Edge, Brave y Firefox por política del sistema, aísla cookies y desactiva fugas WebRTC directas.
- **`harden-network-protocols.ps1`** desactiva LLMNR, NetBIOS sobre TCP/IP, WPAD y SMBv1 (reversible con `-Undo`).

---

## Capa de Inteligencia Artificial DNS y Fortress XDR Local (v4.5.2)

### 1. AI DNS Sentinel (`scripts/ai_dns_*.js`)
- **`ai_dns_features.js`** extrae 18 señales locales sobre cada dominio, tipo de consulta (`TXT`/`NULL`/`ANY`), ratio `NXDOMAIN` y respuestas: entropía de Shannon, DGA de diccionario, phishing/homoglifos IDN, DNS tunneling, Fast-Flux y beaconing temporal.
- **`ai_dns_baseline.js` y `ai_dns_feedback.js`** mantienen perfiles locales de normalidad y una allowlist auditable respetada antes de escalar al XDR.
- **`ai_dns_guard.js`** consulta `POST http://127.0.0.1:18443/v1/analyze/dns` con token Bearer de 256 bits, redacta dominios fuera de `AI_MODE=full` y guarda la caché de dominios evaluados exclusivamente como hashes HMAC con sal local.

### 2. Fortress XDR Local (`fortress-xdr/src/`)
- **Motores rápidos en CPU (`xdr_engines.py`):** 4 modelos ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) con verificación SHA-256 obligatoria (`xdr_integrity.py`), 400 reglas Sigma con evaluación OR/`|all`/`filter` y motor YARA de carga perezosa que libera memoria tras 120 s sin uso.
- **Sensores nativos en vivo:**
  - `xdr_sysmon.py`: lectura incremental nativa mediante `wevtapi.dll` (`EvtQuery`/`EvtNext`/`EvtRender`) sobre Sysmon (IDs 1, 3, 8, 10, 11, 12–14, 22), PowerShell 4104, Security y System con cero subprocesos PowerShell.
  - `xdr_ja4.py`: sensor TLS ClientHello en streaming continuo (`tshark -l -n -Q`) con alimentación al grafo y detección de huellas maliciosas o sin SNI.
  - `xdr_dns_bypass.py`: cruza Sysmon ID 3 (red) con Sysmon ID 22 (DNS) y caché de host `Dnscache` en ventana de 300 s (deduplicación 60 s) para detectar conexiones directas a IP pública sin resolución previa.
  - `xdr_memscan.py`: escaneo pasivo solo lectura (`VirtualQueryEx`) compatible con HVCI/VBS en busca de regiones privadas RWX/YARA en procesos no JIT.
- **Correlación y consenso LLM (`xdr_graph.py` + `xdr_llm_orchestrator.py`):** grafo dirigido temporal de 900 s con deduplicación anti-FP; solo ante amenazas de alta señal arranca bajo demanda `llama-server.exe` (`Foundation-Sec-8B-Instruct-Q4_K_M.gguf`), contrasta especialista contra **Abogado del Diablo**, limpia huérfanos automáticamente al arrancar y descarga la GPU a **0 MiB VRAM** tras 60 s de inactividad.

---

## IDS Pasivo de Red (Snort 2.9.20 Win64 — 76 Reglas)

- **Captura no intrusiva (`scripts/setup-snort.ps1`):** Snort escucha en modo pasivo sobre la NIC física vía **Npcap** (`AdminOnly=1`, `checksum_mode: none`), coexistiendo con `WinDivert`.
- **Cobertura (`config/local.rules`, 76 reglas `SID 1000001`–`1000133`):** dominios monitorizados HTTP/DNS/SNI, ICMP, Nmap (SYN/FIN/XMAS/NULL/Payload), fuerza bruta SSH/RDP/SMB, fugas DNS `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **DoH directo TCP/UDP `443` y SNI**, consultas DNS sobredimensionadas (tunneling), fuga `.onion`, puertos C2 modernos (Cobalt Strike/Sliver/IRC), movimiento lateral (WinRM/WMI/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) y descubrimiento LAN (mDNS/LLMNR/NBT-NS/WPAD).
- **Notificaciones fail-closed y alimentación a XDR:** `snort-notify.ps1` ejecuta bajo `LOCAL SERVICE` (`S-1-5-19`), lee credenciales cifradas con DPAPI (`C:\Snort\etc\notify.env`), sanitiza IPs internas y envía por Tor SOCKS5 sin fallback silencioso; en paralelo `xdr_snort.py` ingiere `alert.ids` hacia el grafo de Fortress XDR.

---

## Capa Anti-Manipulación y Autorreparación

| Control | Script | Mecanismo verificado |
| :--- | :--- | :--- |
| **ACL estricta con purga de SIDs** | `protect-fortress.ps1`, `repair-system.ps1`, `fortress-health.ps1` | Herencia desactivada (`icacls /inheritance:r`), permisos mínimos por ámbitos y purga de ACEs explícitas residuales (`S-1-5-21-...`). |
| **Cerrojos globales sin `Users`** | `fortress-health.ps1` | Mutex separados `Global\FortressStateLock`, `Global\FortressAnalyzer` y `Global\FortressSnortService` con DACL exclusiva `SYSTEM`/`Administradores`. |
| **Supervisión multinivel** | `watchdog.ps1`, `fortress-analyzer.ps1`, `watchdog-guard.ps1` | Watchdog v3.1 escalonado (120 s post-NEWNYM, gracia Tor 75 s), analizador cada 60 s, guardián cada 10 min y recuperación `sc failure`. |
| **Integridad SHA-256 + Authenticode** | `integrity-check.ps1`, `xdr_integrity.py` | Manifiesto verificable de scripts y binarios (`AdGuardHome.exe`, `tor.exe`, `unbound.exe`, `snort.exe`) + modelos ONNX/GGUF. |
| **Firewall entrante y Linux `nftables`** | `protect-fortress.ps1`, `nftables-fortress.sh` | Puertos internos (`3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`) cerrados al exterior; tabla `inet fortress` atómica con bloqueo DoH IPv4/IPv6 en Linux. |
