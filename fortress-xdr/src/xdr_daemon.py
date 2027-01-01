"""Fortress XDR v4.5.2 - daemon principal: sensores + motores + grafo + DNS bypass + memscan + API 18443."""
from __future__ import annotations

import argparse
import hashlib
import os
import signal
import sys
import threading
import time
import traceback

from xdr_config import DATA, get_token, log_event, save_json, free_ram_mb
from xdr_graph import TemporalGraph
from xdr_server import XdrState, is_dry_run, seed_integrity_cache, start_server_thread

# Procesos JIT legitimos excluidos del escaneo RWX automatico para evitar falsos positivos
JIT_ALLOWLIST = {
    "msedge.exe",
    "chrome.exe",
    "brave.exe",
    "firefox.exe",
    "code.exe",
    "node.exe",
    "java.exe",
    "javaw.exe",
    "pwsh.exe",
    "powershell.exe",
    "python.exe",
}

_MEMSCAN_LOCK = threading.Lock()
_MEMSCAN_LAST_PID: dict[int, float] = {}
_PERSIST_LOCK = threading.Lock()
_PERSIST_LAST: dict[tuple[str, str], float] = {}

_SERVICE_EXEC_SUFFIXES = (
    "\\imagepath",
    "\\servicedll",
    "\\failurecommand",
    "\\parameters\\servicedll",
)


def is_persistence_registry_key(key: str) -> bool:
    """Devuelve True solo para claves de persistencia reales (excluye contadores BAM/Tcpip de Windows)."""
    if not key:
        return False
    kl = str(key).lower()
    if any(
        k in kl
        for k in (
            "\\currentversion\\run",
            "\\image file execution options\\",
            "\\explorer\\startupapproved\\",
        )
    ):
        return True
    if "\\currentcontrolset\\services\\" in kl:
        return any(kl.endswith(suf) for suf in _SERVICE_EXEC_SUFFIXES)
    return False


def _maybe_trigger_memscan(state: XdrState, pid_raw, image: str) -> None:
    try:
        pid = int(pid_raw)
    except (TypeError, ValueError):
        return
    if pid <= 4 or pid == os.getpid():
        return
    proc_name = os.path.basename(image or "").lower()
    if proc_name in JIT_ALLOWLIST:
        return
    now = time.time()
    with _MEMSCAN_LOCK:
        if now - _MEMSCAN_LAST_PID.get(pid, 0.0) < 60.0:
            return
        _MEMSCAN_LAST_PID[pid] = now
        if len(_MEMSCAN_LAST_PID) > 512:
            cutoff = now - 300.0
            for k in [k for k, v in _MEMSCAN_LAST_PID.items() if v < cutoff]:
                _MEMSCAN_LAST_PID.pop(k, None)

    def _run():
        try:
            from xdr_memscan import scan_pid_summary

            yara_rules = None
            if state.engines is not None and hasattr(state.engines, "_ensure_yara"):
                yara_rules = state.engines._ensure_yara()
            res = scan_pid_summary(pid, yara_rules=yara_rules)
            if res.get("yara_hits") or (res.get("private_rwx", 0) > 0 and proc_name not in JIT_ALLOWLIST):
                state.add_incident(
                    {
                        "type": "memscan_rwx",
                        "pid": pid,
                        "image_hash": hashlib.sha256((image or "").encode("utf-8", "ignore")).hexdigest()[:16],
                        "private_rwx": res.get("private_rwx", 0),
                        "yara_hits": res.get("yara_hits", []),
                        "ts": time.time(),
                        "dry_run": is_dry_run(),
                    }
                )
        except Exception as exc:
            log_event("memscan", f"error escaneando pid={pid}: {exc}")

    threading.Thread(target=_run, daemon=True, name=f"memscan-{pid}").start()


def build_state() -> XdrState:
    state = XdrState()
    try:
        from xdr_engines import XdrEngines

        state.engines = XdrEngines()
        log_event("daemon", f"motores cargados: {state.engines.status()['models']}")
    except Exception as exc:
        log_event("daemon", f"error motores: {exc}")
    state.graph = TemporalGraph()
    try:
        from xdr_llm_orchestrator import LlmOrchestrator

        state.orchestrator = LlmOrchestrator()
    except Exception as exc:
        log_event("daemon", f"error orquestador: {exc}")
    try:
        from xdr_sysmon import SysmonReader

        state.sysmon = SysmonReader()
    except Exception as exc:
        log_event("daemon", f"error sysmon: {exc}")
    try:
        from xdr_ja4 import Ja4Sensor

        def _on_ja4(row: dict) -> None:
            try:
                if state.graph is not None:
                    state.graph.ingest(row)
                if row.get("malicious") or (not row.get("known") and not row.get("sni_present")):
                    state.add_incident(
                        {
                            "type": "ja4_anomaly",
                            "ja4": row.get("ja4"),
                            "label": row.get("label"),
                            "sni_present": row.get("sni_present"),
                            "dst_ip": row.get("dst_ip", ""),
                            "ts": time.time(),
                            "dry_run": is_dry_run(),
                        }
                    )
            except Exception:
                pass

        state.ja4 = Ja4Sensor(on_event=_on_ja4)
    except Exception as exc:
        log_event("daemon", f"error ja4: {exc}")
    try:
        from xdr_snort import SnortReader

        state.snort = SnortReader()
    except Exception as exc:
        log_event("daemon", f"error snort: {exc}")
    try:
        from xdr_dns_bypass import DnsBypassDetector

        state.dns_bypass = DnsBypassDetector()
    except Exception as exc:
        log_event("daemon", f"error dns_bypass: {exc}")
    try:
        from xdr_integrity import IntegrityVerifier

        iv = IntegrityVerifier().verify_all()
        seed_integrity_cache(iv)
        log_event("daemon", f"integridad artefactos: ok={iv['ok']} count={iv['count']} failed={iv['failed'][:3]}")
    except Exception as exc:
        log_event("daemon", f"error integridad: {exc}")
    return state


def process_event(state: XdrState, ev: dict) -> None:
    state.counters["events"] += 1
    etype = ev.get("type")
    dry = is_dry_run()
    if etype == "dns":
        dom = ev.get("domain") or ""
        if state.dns_bypass is not None:
            for rip in ev.get("resolved_ips") or []:
                state.dns_bypass.note_dns(rip, pid=ev.get("pid"))
        if dom:
            res = state.analyze_dns(dom, pid=ev.get("pid"), source="sysmon")
            ev = dict(ev)
            ev["score"] = res["score_cpu"]
        state.graph.ingest(ev)
        return
    if etype == "network":
        ip = ev.get("ip") or ""
        img = ev.get("image") or ""
        if state.dns_bypass is not None and ip:
            byp = state.dns_bypass.check_connection(
                pid=ev.get("pid"),
                ip=ip,
                process_name=os.path.basename(img),
            )
            for b in byp:
                state.counters["alerts"] += 1
                state.add_incident(
                    {
                        "type": "dns_bypass",
                        "pid": b.get("pid"),
                        "ip": b.get("ip"),
                        "process": b.get("process"),
                        "score": b.get("score", 85),
                        "ts": time.time(),
                        "dry_run": dry,
                    }
                )
                state.graph.ingest({"type": "alert", "pid": b.get("pid"), "sig": "DNS_BYPASS_DETECTED", "ts": time.time()})
    if etype == "process":
        img = ev.get("image") or ""
        if state.engines and img.lower().endswith(".exe") and os.path.exists(img):
            try:
                from xdr_engines import pe_features

                pe_res = state.engines.pe_score(pe_features(img))
                ev = dict(ev)
                ev["pe_score"] = pe_res
            except Exception:
                pass
        if ev.get("suspicious_cmd") and state.engines:
            hits = state.engines.sigma_match(ev)
            sigma = state.engines.yara_scan((ev.get("cmdline") or "").encode("utf-8", "ignore"))
            _maybe_trigger_memscan(state, ev.get("pid"), img)
            if hits or sigma:
                state.add_incident(
                    {
                        "type": "process",
                        "image_hash": hashlib.sha256(img.encode("utf-8", "ignore")).hexdigest()[:16],
                        "sigma_hits": hits,
                        "yara_hits": sigma,
                        "ts": time.time(),
                        "dry_run": dry,
                    }
                )
        if "lsass" in img.lower() or "mimikatz" in (ev.get("cmdline") or "").lower():
            state.add_incident({"type": "credential_access", "ts": time.time(), "dry_run": dry})
    if etype in ("remote_thread", "process_access"):
        _maybe_trigger_memscan(state, ev.get("pid"), ev.get("image") or "")
    if etype == "alert":
        state.counters["alerts"] += 1
        state.add_incident(
            {
                "type": "snort",
                "sid": ev.get("sid"),
                "msg": ev.get("msg", "")[:120],
                "src_ip": ev.get("src_ip"),
                "ts": time.time(),
                "dry_run": dry,
            }
        )
    if etype == "registry":
        key = str(ev.get("key", ""))
        if not is_persistence_registry_key(key):
            return
        khash = hashlib.sha256(key.encode("utf-8", "ignore")).hexdigest()[:16]
        now = time.time()
        pkey = (str(ev.get("pid") or ""), khash)
        should_record = False
        with _PERSIST_LOCK:
            if now - _PERSIST_LAST.get(pkey, 0.0) >= 60.0:
                _PERSIST_LAST[pkey] = now
                should_record = True
                if len(_PERSIST_LAST) > 1024:
                    cutoff = now - 300.0
                    for k in [k for k, v in _PERSIST_LAST.items() if v < cutoff]:
                        _PERSIST_LAST.pop(k, None)
        if should_record:
            state.add_incident(
                {
                    "type": "persistence",
                    "key_hash": khash,
                    "ts": now,
                    "dry_run": dry,
                }
            )
    findings = state.graph.ingest(ev)
    for f in findings:
        state.counters["kill_chains"] += 1
        state.add_incident({"type": "kill_chain", "detail": f, "ts": time.time(), "dry_run": dry})
        log_event("graph", f"kill chain detectada: {f.get('kind')} pasos={f.get('steps')}")
        if state.orchestrator is not None:
            try:
                llm = state.orchestrator.analyze(f, specialist="lora-win-dfir", cpu_score=80)
                state.counters["llm_calls"] += 1 if llm.get("used") else 0
            except Exception:
                pass


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--once", action="store_true", help="procesa una ronda y sale")
    ap.add_argument("--no-server", action="store_true")
    args = ap.parse_args()
    get_token(create=True)
    state = build_state()
    if not args.no_server:
        try:
            start_server_thread(state)
        except Exception as exc:
            log_event("daemon", f"no se pudo iniciar API: {exc}")
    if state.ja4 is not None and state.ja4.available() and not args.once:
        state.ja4.start()
    log_event("daemon", f"iniciado v4.5.2 dry_run={is_dry_run()} ram_libre_mb={free_ram_mb():.0f}")

    running = True

    def _stop(*_):
        nonlocal running
        running = False

    try:
        signal.signal(signal.SIGINT, _stop)
        signal.signal(signal.SIGTERM, _stop)
    except Exception:
        pass

    last_heartbeat = 0.0
    while running:
        try:
            events = []
            if state.sysmon is not None:
                events.extend(state.sysmon.poll())
            if state.snort is not None:
                events.extend(state.snort.poll())
            # Procesar eventos DNS antes que conexiones de red dentro del mismo lote
            events.sort(key=lambda e: 0 if e.get("type") == "dns" else 1)
            for ev in events:
                try:
                    process_event(state, ev)
                except Exception:
                    log_event("daemon", "error evento: " + traceback.format_exc().splitlines()[-1])
            if state.engines is not None and hasattr(state.engines, "maybe_unload_yara"):
                try:
                    state.engines.maybe_unload_yara()
                except Exception:
                    pass
            if time.time() - last_heartbeat > 10:
                last_heartbeat = time.time()
                save_json(
                    DATA / "daemon_status.json",
                    {
                        "pid": os.getpid(),
                        "version": "4.5.2",
                        "ts": time.time(),
                        "dry_run": is_dry_run(),
                        "ram_free_mb": round(free_ram_mb(), 1),
                        "counters": state.counters,
                        "graph": state.graph.snapshot(),
                        "dns_bypass": state.dns_bypass.status() if state.dns_bypass else None,
                        "ja4": state.ja4.status() if state.ja4 else None,
                        "llm_running": state.orchestrator.is_running() if state.orchestrator else False,
                    },
                )
            if args.once:
                break
            time.sleep(2 if events else 3)
        except KeyboardInterrupt:
            break
        except Exception:
            log_event("daemon", "loop error: " + traceback.format_exc().splitlines()[-1])
            time.sleep(2)
    if state.ja4 is not None:
        state.ja4.stop()
    if state.orchestrator is not None:
        state.orchestrator.shutdown()
    log_event("daemon", "detenido")
    return 0


if __name__ == "__main__":
    sys.exit(main())
