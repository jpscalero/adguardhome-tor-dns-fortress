"""Fortress XDR v4.1 - servidor HTTP loopback 127.0.0.1:18443 con Bearer."""
from __future__ import annotations

import hashlib
import hmac
import json
import os
import threading
import time
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import xdr_config
from xdr_config import API_HOST, API_PORT, get_salt, get_token, load_json, save_json, DATA, log_event
from xdr_engines import phishing_score, fast_flux_score, beacon_jitter_score, dictionary_dga_score


def is_dry_run() -> bool:
    """DRY_RUN dinamico (nunca hardcodeado): lee entorno y config en cada llamada."""
    env = os.environ.get("DRY_RUN")
    if env is not None:
        return str(env).strip().lower() not in ("0", "false", "no", "off")
    try:
        return bool(getattr(xdr_config, "DRY_RUN", True))
    except Exception:
        return True


BENIGN_SUFFIXES = (
    ".windowsupdate.com", ".microsoft.com", ".msftncsi.com", ".apple.com", ".icloud.com",
    ".googleapis.com", ".gstatic.com", ".googleusercontent.com", ".googlevideo.com",
    ".cloudflare.com", ".cloudfront.net", ".amazonaws.com", ".azure.com", ".windows.net",
    ".live.com", ".office.com", ".office365.com", ".microsoftonline.com", ".github.com",
    ".githubusercontent.com", ".githubassets.com", ".npmjs.org", ".pythonhosted.org",
    ".digicert.com", ".shopify.com", ".jsdelivr.net", ".fastly.net", ".akamaized.net",
    ".appspot.com", ".google-analytics.com", ".sentry.io", ".trafficmanager.net",
    ".azureedge.net", ".edgesuite.net", ".mzstatic.com", ".cdn-apple.com",
)

INCIDENTS_FILE = DATA / "incidents.json"


def hash_domain(domain: str) -> str:
    salt = get_salt()
    return hmac.new(salt, domain.lower().strip(".").encode("utf-8"), hashlib.sha256).hexdigest()


class XdrState:
    def __init__(self):
        self.engines = None
        self.graph = None
        self.orchestrator = None
        self.sysmon = None
        self.ja4 = None
        self.snort = None
        self.dns_bypass = None
        self.started_at = time.time()
        self.lock = threading.RLock()
        self.counters = {
            "events": 0,
            "dns_queries": 0,
            "alerts": 0,
            "kill_chains": 0,
            "llm_calls": 0,
            "blocked": 0,
        }
        self.incidents: list[dict] = []
        self._load_incidents()

    def _load_incidents(self):
        try:
            self.incidents = load_json(INCIDENTS_FILE, []) or []
        except Exception:
            self.incidents = []

    def add_incident(self, inc: dict):
        with self.lock:
            self.incidents.append(inc)
            self.incidents = self.incidents[-500:]
            try:
                save_json(INCIDENTS_FILE, self.incidents)
            except Exception:
                pass

    def analyze_dns(
        self,
        domain: str,
        pid=None,
        source: str = "api",
        qtype: str | None = None,
        status: str | None = None,
        answers=None,
        beacon=None,
        local_features: dict | None = None,
    ) -> dict:
        eng = self.engines
        d = domain.lower().strip(".")
        started = time.perf_counter()
        lf = local_features if isinstance(local_features, dict) else {}
        qtype_s = str(qtype or lf.get("qtype") or "A").upper()
        status_s = str(status or lf.get("status") or "NOERROR").upper()
        bcn = beacon if isinstance(beacon, dict) else (lf.get("beacon") if isinstance(lf.get("beacon"), dict) else None)
        meta = {
            "qtype": qtype_s,
            "status": status_s,
            "nxdomain_ratio": lf.get("nxdomain_ratio", 1.0 if "NXDOMAIN" in status_s or status_s == "3" else 0.0),
            "unique_subdomains_per_apex": lf.get("unique_subdomains_per_apex", lf.get("unique_subdomains", 0)),
            "iat_cv": (bcn or {}).get("cv", lf.get("iat_cv", 0.0)),
        }
        dga = eng.dga_score(d) if eng else {"available": False, "score": 0.0}
        tun = eng.tunnel_score(d, meta) if eng else {"available": False, "score": 0.0}
        rank = eng.benign_rank(d) if eng else None
        iocs = eng.ioc_lookup(d) if eng else []
        sigma_hits = []
        if eng:
            sigma_hits = eng.sigma_match({"CommandLine": d, "QueryName": d})
        phish = phishing_score(d, rank) if eng else 0.0
        ff = fast_flux_score(answers, eng.ip_asn if eng else None) if eng else 0.0
        bj = beacon_jitter_score(bcn) if eng else 0.0
        # YARA ya NO se ejecuta sobre dominios DNS (solo archivos/memoria).
        yara_hits: list[str] = []
        dga_s = max(float(dga.get("score", 0.0)), dictionary_dga_score(d, rank) if eng else 0.0)
        tun_s = float(tun.get("score", 0.0))
        raw = max(100.0 * dga_s, 100.0 * tun_s, phish, ff, bj)
        bonuses = 0.0
        if iocs:
            bonuses += 40.0
        if sigma_hits:
            bonuses += 20.0
        score = raw + bonuses
        is_extreme_tunnel = tun_s >= 0.85
        strong_signal = bool(iocs) or phish >= 50 or ff >= 50 or bj >= 70 or is_extreme_tunnel
        if rank is not None and rank <= 100000 and not strong_signal:
            score -= 60.0
        elif rank is not None and not is_extreme_tunnel:
            score -= 15.0
        if d.endswith(BENIGN_SUFFIXES) and not iocs and not is_extreme_tunnel and phish < 50:
            score -= 30.0
        score = max(0.0, min(100.0, score))
        score_cpu = int(round(score))
        verdict = "benign"
        if score_cpu >= 70:
            verdict = "malicious"
        elif score_cpu >= 45:
            verdict = "suspicious"
        dry = is_dry_run()
        result = {
            "domain_hash": hash_domain(d),
            "source": source,
            "pid": pid,
            "score_cpu": score_cpu,
            "verdict_cpu": verdict,
            "dga": dga,
            "tunnel": tun,
            "phishing": round(phish, 2),
            "fast_flux": round(ff, 2),
            "beacon": round(bj, 2),
            "qtype": qtype_s,
            "status": status_s,
            "benign_rank": rank,
            "ioc_hits": len(iocs),
            "yara_hits": yara_hits,
            "sigma_hits": sigma_hits[:5],
            "rag": [],
            "dry_run": dry,
            "latency_ms": round((time.perf_counter() - started) * 1000.0, 2),
            "ts": time.time(),
        }
        # LLM bajo demanda
        if self.orchestrator is not None and score_cpu >= 45:
            llm = self.orchestrator.analyze(result, specialist="lora-dns-net", cpu_score=score_cpu)
            result["llm"] = llm
            if llm.get("used"):
                self.counters["llm_calls"] += 1
        with self.lock:
            self.counters["dns_queries"] += 1
        if score_cpu >= 45:
            self.add_incident(
                {
                    "type": "dns",
                    "domain_hash": result["domain_hash"],
                    "score_cpu": score_cpu,
                    "verdict": verdict,
                    "yara_hits": yara_hits,
                    "ts": time.time(),
                    "dry_run": dry,
                    "llm_verdict": (result.get("llm") or {}).get("verdict"),
                }
            )
        return result


STATE = XdrState()


_INTEGRITY_LOCK = threading.Lock()
_INTEGRITY_CACHE: dict = {"data": None, "ts": 0.0, "warming": False}
_INTEGRITY_TTL_S = 300.0


def seed_integrity_cache(res: dict) -> None:
    """Inyecta el resultado de integridad ya verificado en arranque para evitar doble hash del GGUF."""
    if not isinstance(res, dict):
        return
    val = {
        "available": True,
        "ok": bool(res.get("ok")),
        "count": int(res.get("count", 0)),
        "failed": list(res.get("failed") or [])[:5],
    }
    with _INTEGRITY_LOCK:
        _INTEGRITY_CACHE["data"] = val
        _INTEGRITY_CACHE["ts"] = time.time()
        _INTEGRITY_CACHE["warming"] = False


def _refresh_integrity_bg() -> None:
    try:
        from xdr_integrity import IntegrityVerifier

        iv = IntegrityVerifier()
        res = iv.verify_all()
        val = {"available": True, "ok": res["ok"], "count": res["count"], "failed": res["failed"][:5]}
    except Exception as exc:
        val = {"available": False, "error": str(exc)[:120]}
    with _INTEGRITY_LOCK:
        _INTEGRITY_CACHE["data"] = val
        _INTEGRITY_CACHE["ts"] = time.time()
        _INTEGRITY_CACHE["warming"] = False


def _get_integrity_status() -> dict:
    now = time.time()
    trigger = False
    with _INTEGRITY_LOCK:
        data = _INTEGRITY_CACHE["data"]
        stale = (now - float(_INTEGRITY_CACHE["ts"])) > _INTEGRITY_TTL_S
        if (data is None or stale) and not _INTEGRITY_CACHE["warming"]:
            _INTEGRITY_CACHE["warming"] = True
            trigger = True
    if trigger:
        threading.Thread(target=_refresh_integrity_bg, daemon=True, name="xdr-integrity-warm").start()
    if data is not None:
        return data
    return {"available": True, "ok": None, "status": "warming", "count": 0, "failed": []}


def _modules_status() -> dict:
    out = {"integrity": _get_integrity_status()}
    try:
        out["dns_bypass"] = STATE.dns_bypass.status() if STATE.dns_bypass is not None else {"available": True, "alerts": 0}
    except Exception as exc:
        out["dns_bypass"] = {"available": False, "error": str(exc)[:120]}
    try:
        out["ja4"] = STATE.ja4.status() if STATE.ja4 is not None else {"available": False, "running": False, "seen_count": 0}
    except Exception as exc:
        out["ja4"] = {"available": False, "error": str(exc)[:120]}
    try:
        from xdr_memscan import RwxRegion  # noqa: F401

        out["memscan"] = {"available": True, "mode": "readonly_ctypes_hvci"}
    except Exception as exc:
        out["memscan"] = {"available": False, "error": str(exc)[:120]}
    try:
        from xdr_sandbox import status as sb_status

        out["sandbox"] = sb_status()
    except Exception as exc:
        out["sandbox"] = {"available": False, "error": str(exc)[:120]}
    return out


class Handler(BaseHTTPRequestHandler):
    server_version = "FortressXDR/4.5.1"
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt, *args):
        pass

    def _send(self, code: int, obj: dict):
        body = json.dumps(obj, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        try:
            self.wfile.write(body)
        except Exception:
            pass

    def _auth(self) -> bool:
        head = self.headers.get("Authorization", "")
        if not head.startswith("Bearer "):
            return False
        token = head[7:].strip()
        expected = get_token(create=False)
        if not expected:
            return False
        return hmac.compare_digest(token, expected)

    def do_GET(self):
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path
        if path == "/v1/health":
            if not self._auth():
                return self._send(401, {"error": "unauthorized"})
            eng = STATE.engines
            return self._send(
                200,
                {
                    "status": "ok",
                    "version": "4.5.1",
                    "dry_run": is_dry_run(),
                    "uptime_s": round(time.time() - STATE.started_at, 1),
                    "counters": STATE.counters,
                    "engines": eng.status() if eng else {},
                    "graph": STATE.graph.snapshot() if STATE.graph else {},
                    "llm_running": STATE.orchestrator.is_running() if STATE.orchestrator else False,
                    "ja4_available": STATE.ja4.available() if STATE.ja4 else False,
                    "modules": _modules_status(),
                },
            )
        if path == "/v1/incidents":
            if not self._auth():
                return self._send(401, {"error": "unauthorized"})
            qs = urllib.parse.parse_qs(parsed.query)
            limit = min(int(qs.get("limit", ["50"])[0] or 50), 200)
            with STATE.lock:
                items = STATE.incidents[-limit:]
            return self._send(200, {"count": len(items), "incidents": items})
        return self._send(404, {"error": "not_found"})

    def do_POST(self):
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path != "/v1/analyze/dns":
            return self._send(404, {"error": "not_found"})
        if not self._auth():
            return self._send(401, {"error": "unauthorized"})
        try:
            length = int(self.headers.get("Content-Length", "0") or 0)
            if length > 65536:
                return self._send(413, {"error": "too_large"})
            raw = self.rfile.read(length) if length else b"{}"
            body = json.loads(raw.decode("utf-8", "ignore") or "{}")
        except Exception:
            return self._send(400, {"error": "bad_json"})
        domain = str(body.get("domain") or "").strip()
        if not domain or len(domain) > 253 or " " in domain:
            return self._send(400, {"error": "bad_domain"})
        res = STATE.analyze_dns(
            domain,
            pid=body.get("pid"),
            source=str(body.get("source") or "api"),
            qtype=body.get("qtype"),
            status=body.get("status"),
            answers=body.get("answers"),
            beacon=body.get("beacon"),
            local_features=body.get("local_features"),
        )
        return self._send(200, res)


def serve_forever(state: XdrState | None = None):
    global STATE
    if state is not None:
        STATE = state
    server = ThreadingHTTPServer((API_HOST, API_PORT), Handler)
    log_event("server", f"escuchando en http://{API_HOST}:{API_PORT}")
    server.serve_forever()


def start_server_thread(state: XdrState) -> ThreadingHTTPServer:
    global STATE
    STATE = state
    server = ThreadingHTTPServer((API_HOST, API_PORT), Handler)
    threading.Thread(target=server.serve_forever, daemon=True, name="xdr-http").start()
    _get_integrity_status()
    log_event("server", f"escuchando en http://{API_HOST}:{API_PORT}")
    return server
