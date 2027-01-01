#!/usr/bin/env python3
"""ONNX-4: Isolation Forest conductual + JA4, exportado a ONNX."""
from __future__ import annotations

import hashlib
import json
import os
import random
import sys
import time
from pathlib import Path

import numpy as np
from sklearn.ensemble import IsolationForest
from skl2onnx import convert_sklearn
from skl2onnx.common.data_types import FloatTensorType
import onnxruntime as ort

ROOT = Path(os.environ.get("FORTRESS_XDR_ROOT", r"C:\FortressXDR"))
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "src"))
from xdr_engines import BEHAVIOR_FEATURES  # noqa: E402

random.seed(21)
np.random.seed(21)


def normal_vec(rng: random.Random) -> list[float]:
    return [
        rng.uniform(0, 8),  # events
        rng.uniform(1, 5),  # processes
        rng.uniform(0, 12),  # domains
        rng.uniform(0, 8),  # ips
        rng.uniform(0, 5),  # asns
        rng.uniform(0, 1) if rng.random() < 0.85 else rng.uniform(1, 2),
        rng.uniform(0, 0.2),
        rng.uniform(0, 0.2),
        rng.uniform(0, 0.2),
        rng.uniform(0, 0.3),
        rng.uniform(0, 0.3),
    ]


def malicious_vec(rng: random.Random) -> list[float]:
    return [
        rng.uniform(10, 20),
        rng.uniform(6, 10),
        rng.uniform(15, 20),
        rng.uniform(8, 15),
        rng.uniform(5, 10),
        rng.uniform(2, 5),
        rng.uniform(1, 3),
        rng.uniform(1, 3),
        rng.uniform(1, 3),
        rng.uniform(1, 2),
        rng.uniform(1, 5),
    ]


def main():
    t0 = time.time()
    rng = random.Random(2027)
    X = np.array([normal_vec(rng) for _ in range(4000)], dtype=np.float32)
    model = IsolationForest(
        n_estimators=25, contamination=0.03, random_state=21, max_samples=32, n_jobs=-1
    )
    model.fit(X)
    onnx_model = convert_sklearn(
        model,
        initial_types=[("input", FloatTensorType([None, len(BEHAVIOR_FEATURES)]))],
        target_opset={"": 15, "ai.onnx.ml": 3},
        options={id(model): {"score_samples": True}},
    )
    outdir = ROOT / "models" / "onnx"
    outdir.mkdir(parents=True, exist_ok=True)
    out_path = outdir / "behavior_iforest.onnx"
    from skl2onnx.common.data_types import FloatTensorType as FTT  # noqa
    import onnx

    onnx.save(onnx_model, str(out_path))
    sess = ort.InferenceSession(str(out_path), providers=["CPUExecutionProvider"])
    print("OUTPUTS", [(o.name, o.shape) for o in sess.get_outputs()])

    normal = np.array([normal_vec(rng) for _ in range(1000)], dtype=np.float32)
    mal = np.array([malicious_vec(rng) for _ in range(1000)], dtype=np.float32)
    t1 = time.perf_counter()
    raw = sess.run(None, {"input": mal})
    lat = (time.perf_counter() - t1) * 1000.0 / len(mal)
    raw_n = sess.run(None, {"input": normal})

    def anomaly_fraction(raw_out):
        # sklearn IsolationForest ONNX: salida [label, scores]; label -1 anómalo
        for arr in raw_out:
            a = np.asarray(arr).reshape(-1)
            if a.dtype.kind in "iu" or a.dtype == np.int64:
                return float((a == -1).mean())
        return 0.0

    det_mal = anomaly_fraction(raw)
    det_norm = anomaly_fraction(raw_n)
    meta = {
        "model": "behavior_iforest.onnx",
        "task": "behavioural anomaly (Isolation Forest) + JA4 context",
        "features": BEHAVIOR_FEATURES,
        "holdout": {
            "malicious_like_detection": round(det_mal, 4),
            "normal_false_positive_rate": round(det_norm, 4),
        },
        "latency_ms_per_sample_cpu": round(lat, 4),
        "sha256": hashlib.sha256(out_path.read_bytes()).hexdigest(),
        "train_seconds": round(time.time() - t0, 1),
        "data_note": "Entrenado solo con vectores normales sinteticos; validacion con vectores anomalos sinteticos.",
    }
    (outdir / "behavior_meta.json").write_text(json.dumps(meta, indent=1), encoding="utf-8")
    print("HOLDOUT", json.dumps(meta["holdout"]))
    print("LATENCY_MS", round(lat, 4))
    print("EXPORTED", out_path, out_path.stat().st_size)


if __name__ == "__main__":
    main()
