"""Fortress XDR v4.1 - configuracion central, token y guardas de entorno."""
from __future__ import annotations

import json
import os
import secrets
from pathlib import Path

ROOT = Path(os.environ.get("FORTRESS_XDR_ROOT", r"C:\FortressXDR"))
CONFIG = ROOT / "config"
DATA = ROOT / "data"
LOGS = ROOT / "logs"
MODELS = ROOT / "models"
ONNX = MODELS / "onnx"
LLM = MODELS / "llm"
LORA = MODELS / "lora"
INTEL = ROOT / "intel"
RULES = ROOT / "rules"
EVAL = ROOT / "eval"

API_HOST = "127.0.0.1"
API_PORT = int(os.environ.get("FORTRESS_XDR_PORT", "18443"))

LLAMA_HOST = "127.0.0.1"
LLAMA_PORT = int(os.environ.get("FORTRESS_LLAMA_PORT", "11435"))
LLAMA_IDLE_SECONDS = int(os.environ.get("FORTRESS_LLAMA_IDLE", "60"))
LLAMA_BIN = os.environ.get(
    "FORTRESS_LLAMA_BIN",
    str(ROOT / "bin" / "llama-server.exe"),
)
LLAMA_GGUF = os.environ.get(
    "FORTRESS_LLAMA_GGUF",
    str(LLM / "Foundation-Sec-8B-Instruct-Q4_K_M.gguf"),
)

DRY_RUN = os.environ.get("DRY_RUN", "1") != "0"
MIN_FREE_RAM_MB = int(os.environ.get("MIN_FREE_RAM_MB", "2048"))
LLM_MIN_CPU_SCORE = int(os.environ.get("LLM_MIN_CPU_SCORE", "45"))

# Hash salt para persistencia de dominios (nunca en claro en disco)
_SALT_FILE = CONFIG / "hmac.salt"


def _ensure_dirs() -> None:
    for d in (CONFIG, DATA, LOGS, MODELS, ONNX, LLM, LORA, INTEL, RULES, EVAL):
        try:
            d.mkdir(parents=True, exist_ok=True)
        except Exception:
            pass


def get_salt() -> bytes:
    _ensure_dirs()
    if _SALT_FILE.exists():
        raw = _SALT_FILE.read_bytes().strip()
        if len(raw) >= 32:
            return raw
    salt = secrets.token_hex(32).encode("ascii")
    _SALT_FILE.write_bytes(salt)
    return salt


def get_token(create: bool = True) -> str:
    _ensure_dirs()
    f = CONFIG / "api.token"
    if f.exists():
        tok = f.read_text(encoding="utf-8").strip()
        if len(tok) >= 32:
            return tok
    if not create:
        return ""
    tok = secrets.token_urlsafe(32)  # 256 bits
    f.write_text(tok, encoding="utf-8")
    return tok


def free_ram_mb() -> float:
    try:
        import psutil

        return float(psutil.virtual_memory().available) / (1024 * 1024)
    except Exception:
        return 0.0


def log_event(component: str, message: str) -> None:
    import time

    _ensure_dirs()
    line = f"[{time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())}] [{component}] {message}"
    try:
        with (LOGS / "xdr.log").open("a", encoding="utf-8") as fh:
            fh.write(line + "\n")
    except Exception:
        pass


def save_json(path: Path, obj) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(json.dumps(obj, ensure_ascii=False, indent=1), encoding="utf-8")
    os.replace(tmp, path)


def load_json(path: Path, default=None):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except Exception:
        return default
