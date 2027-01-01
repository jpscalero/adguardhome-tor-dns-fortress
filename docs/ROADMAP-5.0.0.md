# 🗺️ Roadmap Maestro e Investigación Profunda: Fortaleza DNS + XDR (`v3.0.0 → v5.0.0`)

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Principio rector:** ninguna versión avanza por estética ni promesas vacías. Cada hito se entrega solo cuando sus criterios de salida tienen verificación automatizada en CI, pruebas de regresión y validación real en vivo (`scripts/test_fortress.ps1`), sin prometer garantías falsas fuera de [docs/LIMITS.md](LIMITS.md).

## Estado Actual Entregado (`v3.0.0` sobre la evolución `2.2.10 → 2.3.0 → 3.0.0`)

Sobre la base endurecida heredada de `2.2.10` y `2.3.0`, la release **`v3.0.0`** consolida una arquitectura unificada de 6 capas ya operativa y verificada en producción:

- **Núcleo DNS, Tor, Unbound y Anti-Fugas:** AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 h RAM, PSL real), puente `doh-tor-bridge.js` (*EDNS0 Padding* 128 B RFC 8467, `IsolateSOCKSAuth`, rotación reactiva), **Unbound recursivo** (`privacy`, anti-rebinding), failsafe *fail-closed* por defecto, Watchdog v3.1 escalonado, `ControlPort` con `CookieAuthentication 1`, DPAPI en `.env` y purga automática de ACEs residuales (`S-1-5-21-...`).
- **AI DNS Sentinel + Fortress XDR Local v4.5.2:** 18 señales DNS locales (`ai_dns_features.js`, baseline, allowlist), API loopback `127.0.0.1:18443` con Bearer 256-bit, **4 modelos ONNX**, **400 reglas Sigma**, **YARA lazy**, **Sysmon nativo `wevtapi.dll`**, **JA4 en streaming (`tshark`)**, **DNS Bypass (Sysmon 3 vs 22 + caché `Dnscache`)**, **Memscan RWX HVCI**, **Grafo Temporal anti-FP** y **LLM 8B bajo demanda** (`Foundation-Sec-8B` + **Abogado del Diablo**, limpieza de huérfanos y **0 MiB VRAM en reposo**).
- **Snort 2.9.20 Win64 IDS ampliado a 76 reglas:** detección pasiva Npcap coexistiendo con WinDivert cubriendo fugas DNS/DoT/DoQ/DoH, DNS tunneling, fuga `.onion`, C2 moderno (Cobalt Strike/Sliver/IRC), movimiento lateral (WinRM/WMI/SMB/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`), alertas `ntfy` DPAPI vía Tor fail-closed y alimentación directa hacia XDR.
- **Calidad y Supply Chain:** **174 tests automatizados** (`140` guard + `11` IA + `3` admin + `20` XDR pytest), CI 7/7 en Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, `gitleaks` sobre historial completo, documentación en 12 idiomas y SLSA Provenance en Releases.

---

## Arquitectura Evolutiva (`v3.0.0 → v5.0.0`)

```mermaid
flowchart LR
    V30["v3.0.0 Actual<br/>DNS+Tor+Unbound<br/>XDR v4.5.2 + Snort 76"] --> V31["v3.1.0<br/>GNN ONNX + 4 QLoRA<br/>Snort-XDR + SMHNR + Panel"]
    V31 --> V35["v3.5.0<br/>Sharding Multi-DoH<br/>ODoH + SPKI + PQ + ECH"]
    V35 --> V40["v4.0.0<br/>WFP Killswitch + Snort 3<br/>Suricata JA4 + Anti-Forense"]
    V40 --> V45["v4.5.0<br/>AllSigned + HMAC-DPAPI<br/>SBOM + Fuzzing + Linux/VLAN"]
    V45 --> V50["v5.0.0<br/>Arti Rust + Vanguards<br/>Hyper-V Whonix + SOC Local"]
```

---

## Mapa de Milestones y 28 RFC Issues en GitHub

Todos los ejes de investigación profunda están registrados como **28 Issues RFC (`#6`–`#33`)** agrupados en **5 Milestones** y sincronizables con GitHub Projects v2 mediante `tools/sync-github-project.ps1`:

| Milestone | Enfoque principal | Issues RFC incluidos |
| :--- | :--- | :--- |
| **`v3.1.0`** | IA/XDR Next-Gen, Pipeline Snort↔XDR, SMHNR y Observabilidad Loopback | `#6`–`#9`, `#16`–`#17`, `#20`, `#23`–`#24`, `#32` |
| **`v3.5.0`** | Anonimato DNS Distribuido, ODoH RFC 9230, Post-Cuántico y ECH | `#12`–`#15`, `#18`–`#19` |
| **`v4.0.0`** | Killswitch WFP en Kernel, Snort 3 / Suricata 7–8 JA4 y Anti-Forense | `#21`–`#22`, `#25`, `#27` |
| **`v4.5.0`** | Privilegios Mínimos (`AllSigned` / `NT SERVICE`), Supply Chain SLSA/SBOM y Linux/VLAN | `#29`–`#31`, `#33` |
| **`v5.0.0`** | Arti Rust + Vanguards, Hyper-V Whonix, Modo Amnésico, ETW-TI y Auto-Respuesta | `#10`–`#11`, `#26`, `#28` |

---

## 1. Track IA, Machine Learning y Fortress XDR Local (`area:ai-xdr`)

- [ ] **(`#6` · v3.1.0) Graph Neural Network (GraphSAGE ONNX) sobre el Grafo Temporal:** puntuar subgrafos heterogéneos `Process -> Domain -> IP -> ASN -> JA4 -> Registry` en CPU (< 8 ms, < 15 MB) para detectar campañas lentas y DGA coordinados antes de su weaponización.
- [ ] **(`#7` · v3.1.0) Compilación y firma de 4 adaptadores QLoRA GGUF reales:** `lora-dns-net`, `lora-win-dfir`, `lora-malware-re` y `lora-devil-advocate` activables en caliente vía `POST /lora-adapters` con 0 MiB VRAM en reposo y determinismo JSON >= 99 %.
- [ ] **(`#8` · v3.1.0) Entrenamiento Adversarial y Calibración Conformal:** endurecer los 4 ONNX frente a DGA de diccionario/Markov adversariales y escalar al LLM únicamente en la banda de incertidumbre calibrada (ECE < 0.03).
- [ ] **(`#9` · v3.1.0) Active Learning en Bucle Cerrado + RAG Híbrido (BM25 + Embeddings ONNX):** aprovechar el triage humano (`ai-fortress-triage.ps1`) con sal HMAC y búsqueda semántica local en `rag.db` (< 15 ms).
- [ ] **(`#10` · v5.0.0) Correlación ETW-TI / AMSI y Detección de Inyección Evasiva:** detectar memoria `MEM_PRIVATE` RX sin respaldo en disco (*Sleep Mask*), verificación en lectura de `ntdll.dll` y eventos Sysmon ID 7 sin romper HVCI.
- [ ] **(`#11` · v5.0.0) Motor de Auto-Respuesta Gradual Reversible (`XDR_RESPONSE_LEVEL=0..3`):** cuarentena DNS temporal en AdGuard, bloqueo IP WFP y suspensión reversible con lista blanca inviolable de procesos críticos y botón `xdr-unblock-all`.

---

## 2. Track Seguridad y Privacidad del Servidor DNS (`area:dns-privacy`)

- [ ] **(`#16` · v3.1.0) Cierre SMHNR, Devolución DNS y Vigilancia Event Log 4946–4948:** fijar `DisableSmartNameResolution=1`, `UseDomainNameDevolution=0` (reversible con `-Undo`) y reparar manipulaciones de `hosts`, Proxy/PAC o Firewall en < 5 s.
- [ ] **(`#17` · v3.1.0) Modo Temporal para Portales Cautivos (`captive-portal.ps1`):** apertura controlada hacia el gateway DHCP con temporizador duro obligatorio de auto-cierre y purga de cachés/sockets.
- [ ] **(`#12` · v3.5.0) Sharding Determinista Multi-Resolutor (HMAC + Circuitos Tor Disjuntos):** repartir dominios `eTLD+1` entre Quad9, Mullvad, DNS.SB, Wikimedia y LibreDNS sobre circuitos Tor independientes para eliminar el punto único de observación.
- [ ] **(`#13` · v3.5.0) Oblivious DoH (ODoH — RFC 9230) y Evaluación de ODoQ sobre Tor:** cifrado HPKE separando Relay y Target + padding adaptativo contra *Website Fingerprinting*.
- [ ] **(`#14` · v3.5.0) Pinning SPKI + Negociación TLS Post-Cuántica (`X25519MLKEM768` / RFC 10024):** rechazo fail-closed ante certificados de CA no fijados e intercambio híbrido ML-KEM-768 contra *"harvest now, decrypt later"*.
- [ ] **(`#15` · v3.5.0) Anti-Rebinding DNS y Caché Suavizada en `doh-tor-bridge.js`:** bloquear respuestas binarias con IPs privadas para dominios públicos en perfil `tor` y suavizar la cadencia de TTL.
- [ ] **(`#18` · v3.5.0) Encrypted Client Hello (ECH) End-to-End y Lista Dinámica DoH/DoQ:** paso íntegro de registros `HTTPS/SVCB` y actualización verificada de IPs DoH bloqueadas IPv4/IPv6.
- [ ] **(`#19` · v3.5.0) Señuelo DNS de 2.ª Generación:** sesiones correlacionadas web + CDN, perfil circadiano día/noche y semilla CSPRNG única por host.

---

## 3. Track Snort IDS y NIDS de Nueva Generación (`area:snort-ids`)

- [ ] **(`#20` · v3.1.0) Expansión de Reglas + Suite PCAP Offline en CI:** perfiles (`strict`/`balanced`/`soc-hunt`), detección ARP/DHCP spoofing y verificación de disparo 100 % automatizada con PCAPs de prueba sin tocar la red.
- [ ] **(`#23` · v3.1.0) Pipeline Bidireccional Snort ↔ Fortress XDR ↔ AdGuard:** atribuir cada alerta `alert.ids` a su `PID` + proceso + historial DNS vía Sysmon ID 3 y adjuntar el veredicto XDR en las notificaciones `ntfy`.
- [ ] **(`#24` · v3.1.0) Actualizador de Reglas Comunitarias (ET Open / Community) vía Tor:** descarga verificada por SOCKS5, validación obligatoria `snort.exe -T` en copia temporal y rollback automático ante anomalías.
- [ ] **(`#21` · v4.0.0) Migración/Coexistencia con Snort 3 (Win64 Npcap):** motor multi-hilo, inspectores modernos DNS/TLS, scripting Lua y salida `alert_json` directa hacia XDR.
- [ ] **(`#22` · v4.0.0) Suricata 7/8 (Linux / Gateway / Hyper-V) con JA4 Nativo y EVE JSON → XDR:** captura `AF_PACKET`, `ja4-fingerprints: yes`, reglas TLS sin SNI y conector `xdr_suricata_eve.py`.

---

## 4. Track Kernel, Anti-Forense y Compartimentación Máxima (`area:kernel-hardening`)

- [ ] **(`#25` · v4.0.0) Killswitch Nativo en Kernel Windows Filtering Platform (WFP `default-deny`):** sublayer reversible permitiendo únicamente loopback `:53`/`:18443`, `tor.exe`/`unbound.exe` y allowlist firmada de procesos.
- [ ] **(`#27` · v4.0.0) Hora Anónima (NTS / `sdwdate` sobre Tor), NCSI Pasivo y Anti-Forense:** eliminar NTP en claro (`time.windows.com`) y sondas NCSI, desactivar `hiberfil.sys`, activar `ClearPageFileAtShutdown` y auditar aleatorización MAC Wi-Fi.
- [ ] **(`#26` · v5.0.0) Motor Tor en Rust (`Arti` 2.x) + `Vanguards` Nativo + Cifrado CGO:** backend memory-safe `-TorEngine arti` con protección nativa frente a descubrimiento de Entry Guards.
- [ ] **(`#28` · v5.0.0) Pasarela Compartimentada Hyper-V tipo Whonix + Perfil Amnésico RAM-Only:** micro-VM pasarela aislada sin ruta física directa desde Windows y volumen RAM cifrado con cero escrituras en SSD/NVMe.

---

## 5. Track Supply Chain, Privilegios Mínimos y Observabilidad (`area:supply-chain`, `area:observability`)

- [ ] **(`#32` · v3.1.0) Dashboard Web Local Zero-Telemetry (`127.0.0.1`) + Prometheus + `fortress-status.ps1`:** consola visual unificada autenticada por Bearer (latencias DNS/Tor, ONNX/LLM/VRAM, grafo Kill-Chain y alertas Snort) con 0 conexiones externas.
- [ ] **(`#29` · v4.5.0) Cuentas Virtuales `NT SERVICE`, Scripts `AllSigned` (TPM/DPAPI) y Manifiesto HMAC-SHA256:** eliminar `-ExecutionPolicy Bypass` de tareas programadas y blindar el manifiesto contra regeneración maliciosa.
- [ ] **(`#30` · v4.5.0) Verificación GPG Tor + Node SHASUMS + SBOM CycloneDX + Builds Reproducibles + OpenSSF Scorecard ≥ 9.0:** empaquetado determinista bit-a-bit con atestación SLSA y SBOM adjunto en cada Release.
- [ ] **(`#31` · v4.5.0) Fuzzing Continuo (DNS / SOCKS5 / XDR API) y CI End-to-End en Windows Sandbox (`.wsb`):** 10.000+ paquetes malformados y ciclo limpio instalar → verificar → desinstalar.
- [ ] **(`#33` · v4.5.0) Paridad Nativa Linux (`systemd` Hardened + eBPF/LSM) y Gateway OpenWrt/VLAN:** captura transparente `DNAT :53` por VLAN (Principal, Invitados, IoT/Smart TV) y aislamiento por `cgroup`/`UID`.

---

## Decisiones Descartadas o Acotadas por Diseño

- **Bloqueo global ciego de QUIC `443/UDP`:** rompe HTTP/3 y videollamadas legítimas; solo se bloquea `443/UDP` hacia IPs DoH públicas conocidas y `853/UDP` (DoQ), dejando el control granular por proceso para WFP (`#25`).
- **Doble VPN comercial sobre Tor sin compartimentación:** añade un tercero centralizado y latencia sin superar al circuito Tor de 3 saltos + Sharding/ODoH.
- **Manipulación de DLLs firmadas de Windows (`ServiceDll` / `ipnathlp.dll.disabled`):** descartado permanentemente por seguridad y estabilidad tras Windows Update.
