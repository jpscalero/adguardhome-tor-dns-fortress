#!/usr/bin/env python3
"""ONNX-1: 1D Char-CNN DGA. Entrena en GPU (RTX 5060) y exporta a ONNX.

Holdout estricto por familia DGA: las familias de holdout NO se ven en train.
Benignos: muestra de Tranco Top 1M (benign_rank.db) con subdominios cloud/CDN.
"""
from __future__ import annotations

import hashlib
import json
import os
import random
import sqlite3
import sys
import time
from pathlib import Path

import numpy as np
import torch
import torch.nn as nn
import onnx
import onnxruntime as ort

ROOT = Path(os.environ.get("FORTRESS_XDR_ROOT", r"C:\FortressXDR"))
TRAIN = Path(r"C:\FortressXDR-Train")
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "src"))
from xdr_engines import encode_domain, domain_lexical_features, MAX_DOMAIN_LEN  # noqa: E402

random.seed(1337)
np.random.seed(1337)
torch.manual_seed(1337)

TLDS = ["com", "net", "org", "info", "biz", "ru", "xyz", "top", "online", "site", "club", "pw", "cc", "io", "co", "us", "de", "uk"]

WORDS_A = (
    "secure cloud mail login update finance bank account service portal news shop store "
    "video music photo game social media online market health travel hotel food home garden "
    "auto tech mobile phone smart data network server host system support help center "
    "best top free new fast easy quick smart pro plus max ultra mega super prime first "
    "world global local daily weekly today live direct instant digital modern simple clean "
    "alpha beta delta omega prime edge core link sync flow pulse wave spark bright clear"
).split()
WORDS_C = (
    "blue red green black white yellow orange purple brown gray pink bronze "
    "north south east west upper lower inner outer central royal grand prime united "
    "city town village county state national regional metro urban rural coastal "
    "stone iron steel wood glass paper cotton leather copper bronze crystal marble "
    "happy lucky sunny windy rainy snowy cloudy stormy foggy misty frosty shiny "
    "quick swift bold calm brave wise kind warm cool cold hot mild fresh sweet "
    "apple berry cherry grape lemon melon peach pear plum olive mango "
    "lion tiger eagle hawk wolf bear fox deer horse camel whale dolphin shark"
).split()
WORDS_B = (
    "silver golden river mountain ocean forest garden bridge castle tower harbor valley "
    "summer winter spring autumn morning evening night light shadow thunder storm"
).split()


def rand_label(rng: random.Random, lo: int, hi: int, alphabet: str) -> str:
    n = rng.randint(lo, hi)
    return "".join(rng.choice(alphabet) for _ in range(n))


def gen_random_alnum(rng):
    return rand_label(rng, 10, 24, "abcdefghijklmnopqrstuvwxyz0123456789") + "." + rng.choice(TLDS)


def gen_conficker_like(rng):
    label = rand_label(rng, 6, 11, "abcdefghijklmnopqrstuvwxyz")
    return label + "." + rng.choice(["com", "net", "org", "info", "biz"])


def gen_ramnit_like(rng):
    syll = ["ba", "ko", "mi", "tu", "re", "sa", "lo", "ni", "da", "pe", "vu", "zi"]
    label = "".join(rng.choice(syll) for _ in range(rng.randint(3, 5))) + str(rng.randint(1, 99))
    return label + "." + rng.choice(TLDS)


def gen_murofet_like(rng):
    label = hashlib.sha256(str(rng.random()).encode()).hexdigest()[: rng.randint(12, 24)]
    return label + "." + rng.choice(TLDS)


def gen_tinba_like(rng):
    return rand_label(rng, 8, 13, "abcdefghijklmnopqrstuvwxyz0123456789") + "." + rng.choice(TLDS)


def gen_dictionary(rng, words):
    label = rng.choice(words) + rng.choice(words)
    if rng.random() < 0.5:
        label += str(rng.randint(0, 9999))
    return label + "." + rng.choice(TLDS)


def make_benign(n=40000):
    con = sqlite3.connect(f"file:{ROOT / 'intel' / 'benign_rank.db'}?mode=ro", uri=True)
    rows = con.execute("SELECT domain FROM domains WHERE rank <= 200000").fetchall()
    con.close()
    rng = random.Random(42)
    rng.shuffle(rows)
    domains = [r[0] for r in rows[:n]]
    # anadir subdominios cloud/CDN realistas
    extra = []
    for d in domains[: n // 4]:
        label = rng.choice(["api", "cdn", "static", "auth", "login", "telemetry", "assets", "media", "edge", "mail"])
        extra.append(f"{label}.{d}")
    # negativos duros: subdominios telematicos reales y etiquetas largas legitimas
    for d in domains[: n // 6]:
        if rng.random() < 0.5:
            extra.append(f"{rng.choice(['cdn','static','assets','img','edge','api'])}-{rng.randint(100000,99999999)}.{d}")
    return domains + extra


def main():
    t0 = time.time()
    (TRAIN / "datasets").mkdir(parents=True, exist_ok=True)
    rng = random.Random(1234)
    families_train = {
        "random_alnum": gen_random_alnum,
        "conficker_like": gen_conficker_like,
        "ramnit_like": gen_ramnit_like,
        "dict_A": lambda r: gen_dictionary(r, WORDS_A),
        "dict_C": lambda r: gen_dictionary(r, WORDS_C),
    }
    families_holdout = {
        "murofet_like": gen_murofet_like,
        "tinba_like": gen_tinba_like,
        "dict_B": lambda r: gen_dictionary(r, WORDS_B),
    }
    weights = {"random_alnum": 6000, "conficker_like": 6000, "ramnit_like": 6000, "dict_A": 30000, "dict_C": 30000}
    train_domains = []
    for fam, fn in families_train.items():
        for _ in range(weights.get(fam, 9000)):
            train_domains.append((fn(rng), 1, fam))
    hold_domains = []
    for fam, fn in families_holdout.items():
        for _ in range(2500):
            hold_domains.append((fn(rng), 1, fam))

    benign = make_benign(52000)
    split = int(len(benign) * 0.85)
    for d in benign[:split]:
        train_domains.append((d, 0, "benign"))
    benign_hold = []
    for d in benign[split:]:
        hold_domains.append((d, 0, "benign"))
        benign_hold.append((d, 0))

    rng.shuffle(train_domains)
    print(f"train={len(train_domains)} holdout={len(hold_domains)} holdout_families={list(families_holdout)}")

    def encode(ds):
        ids = np.array([encode_domain(d) for d, _, _ in ds], dtype=np.int64)
        lex = np.array([domain_lexical_features(d) for d, _, _ in ds], dtype=np.float32)
        y = np.array([lbl for _, lbl, _ in ds], dtype=np.float32)
        return ids, lex, y

    Xtr_ids, Xtr_lex, ytr = encode(train_domains)
    Xte_ids, Xte_lex, yte = encode(hold_domains)

    class CharCNN(nn.Module):
        def __init__(self):
            super().__init__()
            self.emb = nn.Embedding(45, 24, padding_idx=0)
            self.conv = nn.Sequential(
                nn.Conv1d(24, 64, 3, padding=1),
                nn.ReLU(),
                nn.Conv1d(64, 64, 5, padding=2),
                nn.ReLU(),
                nn.AdaptiveMaxPool1d(1),
            )
            self.head = nn.Sequential(nn.Linear(64 + 7, 32), nn.ReLU(), nn.Linear(32, 1))

        def forward(self, ids, lex):
            x = self.emb(ids).transpose(1, 2)
            x = self.conv(x).squeeze(-1)
            x = torch.cat([x, lex], dim=1)
            return self.head(x).squeeze(-1)

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    print("device:", device, torch.cuda.get_device_name(0) if torch.cuda.is_available() else "")
    model = CharCNN().to(device)
    opt = torch.optim.Adam(model.parameters(), lr=1.5e-3, weight_decay=1e-5)
    loss_fn = nn.BCEWithLogitsLoss()
    ds = torch.utils.data.TensorDataset(
        torch.from_numpy(Xtr_ids), torch.from_numpy(Xtr_lex), torch.from_numpy(ytr)
    )
    dl = torch.utils.data.DataLoader(ds, batch_size=512, shuffle=True)
    epochs = 8
    for ep in range(epochs):
        model.train()
        total = 0.0
        for ids, lex, y in dl:
            ids, lex, y = ids.to(device), lex.to(device), y.to(device)
            opt.zero_grad()
            logits = model(ids, lex)
            loss = loss_fn(logits, y)
            loss.backward()
            opt.step()
            total += float(loss.item()) * len(y)
        print(f"epoch {ep+1}/{epochs} loss={total/len(ds):.4f}")

    model.eval()
    # export ONNX
    outdir = ROOT / "models" / "onnx"
    outdir.mkdir(parents=True, exist_ok=True)
    out_path = outdir / "dga_charcnn.onnx"
    dummy_ids = torch.zeros((1, MAX_DOMAIN_LEN), dtype=torch.int64, device=device)
    dummy_lex = torch.zeros((1, 7), dtype=torch.float32, device=device)
    torch.onnx.export(
        model,
        (dummy_ids, dummy_lex),
        str(out_path),
        input_names=["domain_ids", "lexical"],
        output_names=["prob"],
        dynamic_axes={"domain_ids": {0: "batch"}, "lexical": {0: "batch"}, "prob": {0: "batch"}},
        opset_version=15,
        dynamo=False,
    )
    onnx.checker.check_model(onnx.load(str(out_path)))

    # evaluacion holdout con ONNX en CPU
    sess = ort.InferenceSession(str(out_path), providers=["CPUExecutionProvider"])
    t1 = time.perf_counter()
    outs = sess.run(None, {"domain_ids": Xte_ids, "lexical": Xte_lex})[0].reshape(-1)
    lat = (time.perf_counter() - t1) * 1000.0 / len(Xte_ids)
    probs = 1.0 / (1.0 + np.exp(-outs))
    pred = (probs >= 0.5).astype(int)

    def metrics_for(mask):
        y = yte[mask].astype(int)
        p = pred[mask]
        tp = int(((p == 1) & (y == 1)).sum())
        fp = int(((p == 1) & (y == 0)).sum())
        fn = int(((p == 0) & (y == 1)).sum())
        tn = int(((p == 0) & (y == 0)).sum())
        recall = tp / (tp + fn) if tp + fn else 0.0
        fpr = fp / (fp + tn) if fp + tn else 0.0
        prec = tp / (tp + fp) if tp + fp else 0.0
        f1 = 2 * prec * recall / (prec + recall) if prec + recall else 0.0
        return {"n": int(mask.sum()), "recall": round(recall, 4), "fpr": round(fpr, 4), "precision": round(prec, 4), "f1": round(f1, 4)}

    fams = np.array([f for _, _, f in hold_domains])
    per_family = {}
    for fam in list(families_holdout) + ["benign"]:
        per_family[fam] = metrics_for(fams == fam)
    overall = metrics_for(np.ones(len(yte), dtype=bool))
    meta = {
        "model": "dga_charcnn.onnx",
        "task": "DGA domain classification",
        "trained_on": f"Tranco Top1M benign + synthetic {list(families_train)}",
        "holdout_families": list(families_holdout),
        "holdout": overall,
        "per_family": per_family,
        "latency_ms_per_sample_cpu": round(lat, 4),
        "threshold": 0.5,
        "sha256": hashlib.sha256(out_path.read_bytes()).hexdigest(),
        "train_seconds": round(time.time() - t0, 1),
        "data_note": "DGA positivos generados con algoritmos sinteticos por familia; holdout por familia no vista.",
    }
    (outdir / "dga_meta.json").write_text(json.dumps(meta, indent=1), encoding="utf-8")
    print("HOLDOUT", json.dumps(overall))
    print("PER_FAMILY", json.dumps(per_family))
    print("LATENCY_MS", round(lat, 4))
    print("EXPORTED", out_path, out_path.stat().st_size)


if __name__ == "__main__":
    main()
