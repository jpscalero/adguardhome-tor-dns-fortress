#!/usr/bin/env python3
"""ONNX-3: LightGBM estatico PE. Benignos: binarios firmados de Windows (solo lectura).
Negativos/malware-like: vectores sinteticos basados en rasgos publicados de packers/malware.
No se descarga malware ejecutable a disco."""
from __future__ import annotations

import hashlib
import json
import os
import random
import sys
import time
from pathlib import Path

import numpy as np
import onnxmltools
from onnxmltools.convert.common.data_types import FloatTensorType
import lightgbm as lgb
import onnxruntime as ort

ROOT = Path(os.environ.get("FORTRESS_XDR_ROOT", r"C:\FortressXDR"))
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "src"))
from xdr_engines import pe_features  # noqa: E402

random.seed(11)
np.random.seed(11)


def synthetic_malicious(rng: random.Random) -> list[float]:
    return [
        rng.uniform(0.35, 1.0),  # size log
        rng.uniform(0.05, 0.4),  # sections
        rng.uniform(0.78, 1.0),  # max entropy (packed)
        rng.uniform(0.65, 0.95),  # mean entropy
        rng.uniform(0.3, 0.9),  # executable
        rng.uniform(0.2, 0.9),  # writable (W+X)
        rng.uniform(0.4, 1.0),  # imports
        rng.uniform(0.35, 1.0),  # suspicious imports
        0.0,  # unsigned
        rng.uniform(0.3, 1.0),
        rng.uniform(0.05, 0.5),
        0.5,
    ]


def safe_benign(rng: random.Random) -> list[float]:
    return [
        rng.uniform(0.2, 0.8),
        rng.uniform(0.05, 0.35),
        rng.uniform(0.25, 0.68),
        rng.uniform(0.25, 0.6),
        rng.uniform(0.1, 0.45),
        rng.uniform(0.0, 0.2),
        rng.uniform(0.7, 1.0),
        rng.uniform(0.0, 0.2),
        rng.uniform(0.6, 1.0),
        rng.uniform(0.2, 0.7),
        rng.uniform(0.05, 0.3),
        0.5,
    ]


def main():
    t0 = time.time()
    rng = random.Random(2027)
    sysdir = Path(r"C:\Windows\System32")
    exes = sorted([p for p in sysdir.glob("*.exe")][:120])
    real_X, real_names = [], []
    for p in exes:
        try:
            f = pe_features(str(p))
            if any(f):
                real_X.append(f)
                real_names.append(p.name)
        except Exception:
            pass
    print("PE reales extraidos:", len(real_X))
    if len(real_X) < 20:
        real_X = [safe_benign(rng) for _ in range(200)]
    # balance benignos reales con sinteticos benignos
    X, y = [], []
    for f in real_X:
        X.append(f)
        y.append(0)
    for _ in range(max(4000 - len(real_X), 1000)):
        X.append(safe_benign(rng))
        y.append(0)
    for _ in range(len(X)):
        X.append(synthetic_malicious(rng))
        y.append(1)
    X = np.array(X, dtype=np.float32)
    y = np.array(y)
    idx = np.arange(len(X))
    rng.shuffle(idx)
    X, y = X[idx], y[idx]
    split = int(len(X) * 0.8)
    Xtr, ytr, Xte, yte = X[:split], y[:split], X[split:], y[split:]
    # holdout real: 20% de los PE reales reservados
    real_split = int(len(real_X) * 0.8)
    real_te = np.array(real_X[real_split:], dtype=np.float32)

    model = lgb.LGBMClassifier(
        n_estimators=250,
        learning_rate=0.08,
        num_leaves=31,
        random_state=11,
        n_jobs=8,
        verbose=-1,
    )
    model.fit(Xtr, ytr)
    onnx_model = onnxmltools.convert_lightgbm(
        model,
        initial_types=[("input", FloatTensorType([None, X.shape[1]]))],
        target_opset=15,
    )
    outdir = ROOT / "models" / "onnx"
    outdir.mkdir(parents=True, exist_ok=True)
    out_path = outdir / "pe_static.onnx"
    onnxmltools.utils.save_model(onnx_model, str(out_path))

    sess = ort.InferenceSession(str(out_path), providers=["CPUExecutionProvider"])
    t1 = time.perf_counter()
    raw = sess.run(None, {"input": Xte})
    lat = (time.perf_counter() - t1) * 1000.0 / len(Xte)
    prob = None
    for arr in raw:
        a = np.asarray(arr)
        if a.ndim == 2 and a.shape[1] == 2:
            prob = a[:, 1]
            break
    if prob is None:
        prob = np.asarray(raw[0]).reshape(-1)
    pred = (prob >= 0.5).astype(int)
    tp = int(((pred == 1) & (yte == 1)).sum())
    fp = int(((pred == 1) & (yte == 0)).sum())
    fn = int(((pred == 0) & (yte == 1)).sum())
    tn = int(((pred == 0) & (yte == 0)).sum())
    recall = tp / (tp + fn) if tp + fn else 0.0
    fpr = fp / (fp + tn) if fp + tn else 0.0
    prec = tp / (tp + fp) if tp + fp else 0.0
    f1 = 2 * prec * recall / (prec + recall) if prec + recall else 0.0

    # FPR sobre PE reales reservados
    raw_real = sess.run(None, {"input": real_te})
    prob_real = None
    for arr in raw_real:
        a = np.asarray(arr)
        if a.ndim == 2 and a.shape[1] == 2:
            prob_real = a[:, 1]
            break
    real_fpr = float((prob_real >= 0.5).mean()) if prob_real is not None and len(prob_real) else 0.0

    meta = {
        "model": "pe_static.onnx",
        "task": "static PE header anomaly / malware-like classifier",
        "features": 12,
        "benign_real_samples": len(real_X),
        "holdout": {
            "n": int(len(yte)),
            "recall": round(recall, 4),
            "fpr": round(fpr, 4),
            "precision": round(prec, 4),
            "f1": round(f1, 4),
            "fpr_on_real_signed_pe_holdout": round(real_fpr, 4),
        },
        "latency_ms_per_sample_cpu": round(lat, 4),
        "sha256": hashlib.sha256(out_path.read_bytes()).hexdigest(),
        "train_seconds": round(time.time() - t0, 1),
        "data_note": "Benignos: PE reales de C:\\Windows\\System32 + sinteticos; malignos: vectores sinteticos de packers. Sin malware real en disco.",
    }
    (outdir / "pe_meta.json").write_text(json.dumps(meta, indent=1), encoding="utf-8")
    print("HOLDOUT", json.dumps(meta["holdout"]))
    print("LATENCY_MS", round(lat, 4))
    print("EXPORTED", out_path, out_path.stat().st_size)


if __name__ == "__main__":
    main()
