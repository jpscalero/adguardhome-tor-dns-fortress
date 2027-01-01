#!/usr/bin/env python3
"""Agrega metricas holdout de los 4 ONNX y mide latencia CPU con el venv ligero."""
from __future__ import annotations

import json
import os
import sys
import time
from pathlib import Path

import numpy as np
import onnxruntime as ort

ROOT = Path(os.environ.get("FORTRESS_XDR_ROOT", r"C:\FortressXDR"))
ONNX = ROOT / "models" / "onnx"
EVAL = ROOT / "eval"
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "src"))
from xdr_engines import encode_domain, domain_lexical_features, tunnel_features, behavior_features  # noqa: E402


def bench(sess, feed, n=200):
    t0 = time.perf_counter()
    for _ in range(n):
        sess.run(None, feed)
    return round((time.perf_counter() - t0) * 1000.0 / n, 4)


def main():
    EVAL.mkdir(parents=True, exist_ok=True)
    out = {"models": {}, "total_size_mb": 0.0}
    total = 0
    # DGA
    p = ONNX / "dga_charcnn.onnx"
    if p.exists():
        meta = json.loads((ONNX / "dga_meta.json").read_text(encoding="utf-8"))
        s = ort.InferenceSession(str(p), providers=["CPUExecutionProvider"])
        feed = {
            "domain_ids": np.array([encode_domain("example.com")], dtype=np.int64),
            "lexical": np.array([domain_lexical_features("example.com")], dtype=np.float32),
        }
        out["models"]["dga"] = {
            "file": p.name, "size_mb": round(p.stat().st_size / 1048576, 3),
            "latency_ms_cpu": bench(s, feed), "holdout": meta.get("holdout"),
            "per_family": meta.get("per_family"), "sha256": meta.get("sha256"),
            "data_note": meta.get("data_note"),
        }
        total += p.stat().st_size
    for key, fname, featfn in [
        ("tunnel", "tunnel_lgbm.onnx", lambda: tunnel_features("a" * 50 + ".example.net")),
        ("pe", "pe_static.onnx", lambda: [0.5] * 12),
    ]:
        p = ONNX / fname
        if p.exists():
            meta = json.loads((ONNX / (key + "_meta.json")).read_text(encoding="utf-8"))
            s = ort.InferenceSession(str(p), providers=["CPUExecutionProvider"])
            x = np.array([featfn()], dtype=np.float32)
            feed = {s.get_inputs()[0].name: x}
            out["models"][key] = {
                "file": p.name, "size_mb": round(p.stat().st_size / 1048576, 3),
                "latency_ms_cpu": bench(s, feed), "holdout": meta.get("holdout"),
                "per_family": meta.get("per_family"), "sha256": meta.get("sha256"),
                "data_note": meta.get("data_note"),
            }
            total += p.stat().st_size
    p = ONNX / "behavior_iforest.onnx"
    if p.exists():
        meta = json.loads((ONNX / "behavior_meta.json").read_text(encoding="utf-8"))
        s = ort.InferenceSession(str(p), providers=["CPUExecutionProvider"])
        x = np.array([behavior_features({"event_count": 2})], dtype=np.float32)
        feed = {s.get_inputs()[0].name: x}
        out["models"]["behavior"] = {
            "file": p.name, "size_mb": round(p.stat().st_size / 1048576, 3),
            "latency_ms_cpu": bench(s, feed), "holdout": meta.get("holdout"),
            "sha256": meta.get("sha256"), "data_note": meta.get("data_note"),
        }
        total += p.stat().st_size
    out["total_size_mb"] = round(total / 1048576, 3)
    out["onnxruntime"] = ort.__version__
    (EVAL / "onnx_metrics.json").write_text(json.dumps(out, indent=1), encoding="utf-8")
    print(json.dumps(out, indent=1))


if __name__ == "__main__":
    main()
