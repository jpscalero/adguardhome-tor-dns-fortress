FORTRESS XDR v4.5.1 — Defensa Local Autonoma para AdGuardHome-Tor-DNS-Fortress
=============================================================================

Modulo XDR 100% local y autonomo (Windows 11) integrado en el proyecto DNS
Fortress mediante API loopback 127.0.0.1:18443 con autenticacion Bearer 256-bit
y modo sombra DRY_RUN=1 por defecto.

Componentes incluidos (codigo fuente, configuracion y tests; sin binarios ni modelos):
- src/xdr_sysmon.py          Lector nativo Win32 wevtapi.dll (EventRecordID, cero PowerShell)
                             para Sysmon (1/3/8/10/11/12-14/22 + QueryResults), PowerShell 4104,
                             Security (4625/4698/1102) y System (7045).
- src/xdr_engines.py         Motores locales: 4 ONNX (DGA CharCNN, Tunneling 18 features,
                             PE static, Behavior Isolation Forest), YARA lazy (TTL 120s),
                             Sigma (OR/|all/filtros), phishing/homoglifos/Levenshtein,
                             Fast-Flux, beacon jitter e inteligencia local SQLite.
- src/xdr_dns_bypass.py      Detector DNS Bypass (Sysmon 3 vs Sysmon 22, ventana 300s).
- src/xdr_ja4.py             Sensor JA4 pasivo en streaming sobre TShark (-l -n -Q).
- src/xdr_memscan.py         Escaner RWX de solo lectura compatible con HVCI.
- src/xdr_sandbox.py         Generador de plantillas Windows Sandbox (.wsb, sin red, RO).
- src/xdr_graph.py           Grafo temporal de 15 minutos y deteccion de Kill Chains.
- src/xdr_integrity.py       Verificacion SHA-256 fail-safe de artefactos antes de cargar.
- src/xdr_llm_orchestrator.py Orquestador LLM local bajo demanda (llama-server + especialistas
                             JSON + Abogado del Diablo + descarga automatica tras inactividad).
- src/xdr_intel_updater.py   Actualizador de inteligencia de amenazas fail-closed via Tor.
- src/xdr_snort.py           Ingesta de alertas de Snort IDS.
- src/xdr_daemon.py          Daemon principal (sensores, motores, grafo, DNS bypass, memscan).
- src/xdr_server.py          Servidor HTTP loopback 127.0.0.1:18443 (/v1/health, /v1/analyze/dns).
- config/sysmon-fortress.xml Politica Sysmon Schema 4.90 con captura activa de Event ID 3.
- scripts/install-xdr.ps1    Instalador de tareas programadas SYSTEM en C:\FortressXDR.
- scripts/harden-windows-active.ps1 Endurecimiento activo reversible de Windows (ASR/Defender/navegadores).
- training/                  Scripts de entrenamiento local de modelos ONNX y especialistas.
- eval/redteam_eval.py       Evaluacion holdout Red Team (DGA, tunneling, phishing, bypass, kill chains).
- tests/                     Suite pytest (18 pruebas unitarias y de integracion).

Nota: Los modelos ONNX/GGUF, bases SQLite, tokens y claves HMAC se generan o
descargan localmente en C:\FortressXDR y nunca se suben al repositorio Git.
