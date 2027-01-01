#!/usr/bin/env python3
"""ONNX-2: LightGBM DNS tunneling y C2 con 18 features y metadatos (qtype/NXDOMAIN/jitter)."""
from __future__ import annotations

import base64
import hashlib
import json
import os
import random
import sqlite3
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
from xdr_engines import TUNNEL_FEATURES, tunnel_features  # noqa: E402

random.seed(7)
np.random.seed(7)


def b32(s: bytes) -> str:
    return base64.b32encode(s).decode().rstrip("=").lower()


def b64url(s: bytes) -> str:
    return base64.urlsafe_b64encode(s).decode().rstrip("=").lower()


def tool_domain(tool: str, idx: int, rng: random.Random) -> tuple[str, dict]:
    raw = hashlib.sha256(f"{tool}-{idx}-{rng.random()}".encode()).digest()
    meta = {
        "qtype": "TXT",
        "nxdomain_ratio": rng.uniform(0.55, 0.95),
        "unique_subdomains_per_apex": rng.randint(25, 180),
        "iat_cv": rng.uniform(0.05, 0.25),
    }
    if tool == "iodine":
        payload = b32(raw * 2)[: rng.randint(48, 58)]
        return f"{payload}.t1.example.net", meta
    if tool == "dnscat2":
        payload = raw.hex()[: rng.randint(40, 62)]
        return f"{payload}.dnscat.example.org", meta
    if tool == "dns_shell":
        inner = b64url(raw * 2)[: rng.randint(30, 55)]
        return f"{inner}.{b64url(raw)[:6]}.tun.example.com", meta
    if tool == "dns2tcp":
        payload = b64url(raw * 3)[: rng.randint(55, 63)]
        return f"{payload}.{b64url(raw)[:8]}.srv.example.net", meta
    if tool == "cobalt_strike":
        enc = b64url(raw * 3)[: rng.randint(44, 60)]
        m2 = dict(meta)
        m2["nxdomain_ratio"] = rng.uniform(0.7, 0.98)
        return f"cdn-{enc}.cloudfront.example.net", m2
    raise ValueError(tool)


def benign_domains(n: int) -> list[tuple[str, dict]]:
    con = sqlite3.connect(f"file:{ROOT / 'intel' / 'benign_rank.db'}?mode=ro", uri=True)
    rows = [r[0] for r in con.execute("SELECT domain FROM domains WHERE rank <= 300000").fetchall()]
    con.close()
    rng = random.Random(99)
    rng.shuffle(rows)
    out = []
    for d in rows[:n]:
        out.append((d, {"qtype": "A", "nxdomain_ratio": 0.0, "unique_subdomains_per_apex": 1, "iat_cv": rng.uniform(0.6, 2.5)}))
    # subdominios DNS legítimos largos (CDN, tracking, verificacion, TXT SPF/DMARC)
    for d in rows[n : n + n // 3]:
        kind = rng.random()
        if kind < 0.45:
            sub = rng.choice(["a1b2c3d4e5", "verification", "telemetry-eu-west-1", "_dmarc", "s3-eu-central-1", "d12345abcdefgh"])
            out.append((f"{sub}.{d}", {"qtype": "TXT" if sub == "_dmarc" else "A", "nxdomain_ratio": 0.0, "unique_subdomains_per_apex": rng.randint(1, 6), "iat_cv": rng.uniform(0.6, 2.0)}))
        elif kind < 0.75:
            label = hashlib.md5(d.encode()).hexdigest()
            out.append((f"{label[:20]}.{d}", {"qtype": "A", "nxdomain_ratio": 0.0, "unique_subdomains_per_apex": rng.randint(1, 8), "iat_cv": rng.uniform(0.5, 2.0)}))
        else:
            out.append((f"api-{rng.randint(1000,999999)}.{d}", {"qtype": "A", "nxdomain_ratio": 0.02, "unique_subdomains_per_apex": rng.randint(2, 10), "iat_cv": rng.uniform(0.4, 2.0)}))
    return out


def main():
    t0 = time.time()
    rng = random.Random(555)
    train_tools = ["iodine", "dnscat2", "dns_shell"]
    hold_tools = ["dns2tcp", "cobalt_strike"]
    Xtr, ytr = [], []
    for tool in train_tools:
        for i in range(6000):
            d, meta = tool_domain(tool, i, rng)
            Xtr.append(tunnel_features(d, meta))
            ytr.append(1)
    hold = []
    for tool in hold_tools:
        for i in range(2500):
            d, meta = tool_domain(tool, i, rng)
            hold.append((d, 1, tool, meta))
    benign = benign_domains(45000)
    split = int(len(benign) * 0.85)
    for d, meta in benign[:split]:
        Xtr.append(tunnel_features(d, meta))
        ytr.append(0)
    for d, meta in benign[split:]:
        hold.append((d, 0, "benign", meta))

    Xtr = np.array(Xtr, dtype=np.float32)
    ytr = np.array(ytr)
    Xte = np.array([tunnel_features(d, meta) for d, _, _, meta in hold], dtype=np.float32)
    yte = np.array([lbl for _, lbl, _, _ in hold])
    fams = np.array([f for _, _, f, _ in hold])
    print("train", Xtr.shape, "holdout", Xte.shape, "features", len(TUNNEL_FEATURES))

    model = lgb.LGBMClassifier(
        n_estimators=260,
        learning_rate=0.07,
        num_leaves=63,
        subsample=0.9,
        colsample_bytree=0.9,
        random_state=7,
        n_jobs=8,
        verbose=-1,
    )
    model.fit(Xtr, ytr)
    onnx_model = onnxmltools.convert_lightgbm(
        model,
        initial_types=[("input", FloatTensorType([None, Xtr.shape[1]]))],
        target_opset=15,
    )
    outdir = ROOT / "models" / "onnx"
    outdir.mkdir(parents=True, exist_ok=True)
    out_path = outdir / "tunnel_lgbm.onnx"
    onnxmltools.utils.save_model(onnx_model, str(out_path))

    sess = ort.InferenceSession(str(out_path), providers=["CPUExecutionProvider"])
    t1 = time.perf_counter()
    raw = sess.run(None, {"input": Xte})
    lat = (time.perf_counter() - t1) * 1000.0 / len(Xte)
    prob_arr = None
    for arr in raw:
        a = np.asarray(arr)
        if a.ndim == 2 and a.shape[1] == 2:
            prob_arr = a[:, 1]
            break
    if prob_arr is None:
        prob_arr = np.asarray(raw[0]).reshape(-1)
    pred = (prob_arr >= 0.5).astype(int)

    def m(mask):
        y = yte[mask].astype(int)
        p = pred[mask]
        tp = int(((p == 1) & (y == 1)).sum())
        fp = int(((p == 1) & (y == 0)).sum())
        fn = int(((p == 0) & (y == 1)).sum())
        tn = int(((p == 0) & (y == 0)).sum())
        rec = tp / (tp + fn) if tp + fn else 0.0
        fpr = fp / (fp + tn) if fp + tn else 0.0
        prec = tp / (tp + fp) if tp + fp else 0.0
        f1 = 2 * prec * rec / (prec + rec) if prec + rec else 0.0
        return {"n": int(mask.sum()), "recall": round(rec, 4), "fpr": round(fpr, 4), "precision": round(prec, 4), "f1": round(f1, 4)}

    per_family = {f: m(fams == f) for f in hold_tools + ["benign"]}
    overall = m(np.ones(len(yte), dtype=bool))
    meta = {
        "model": "tunnel_lgbm.onnx",
        "task": "DNS tunneling / C2 detection",
        "features": len(TUNNEL_FEATURES),
        "feature_names": TUNNEL_FEATURES,
        "trained_tools": train_tools,
        "holdout_tools": hold_tools,
        "holdout": overall,
        "per_family": per_family,
        "latency_ms_per_sample_cpu": round(lat, 4),
        "sha256": hashlib.sha256(out_path.read_bytes()).hexdigest(),
        "train_seconds": round(time.time() - t0, 1),
        "data_note": "18 rasgos con meta (qtype/NXDOMAIN/unique_subdomains/iat_cv); train iodine/dnscat2/dns_shell; holdout dns2tcp/Cobalt Strike.",
    }
    (outdir / "tunnel_meta.json").write_text(json.dumps(meta, indent=1), encoding="utf-8")
    print("HOLDOUT", json.dumps(overall))
    print("PER_FAMILY", json.dumps(per_family))
    print("LATENCY_MS", round(lat, 4))
    print("EXPORTED", out_path, out_path.stat().st_size)


if __name__ == "__main__":
    main()
