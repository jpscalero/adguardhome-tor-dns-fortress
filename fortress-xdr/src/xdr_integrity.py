"""Fortress XDR v4.5 - verificacion SHA-256 obligatoria de artefactos antes de cargar."""
from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(r"C:\FortressXDR")
MANIFEST = ROOT / "config" / "artifacts.sha256.json"


def sha256_file(path: str | Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


class IntegrityVerifier:
    """Carga manifest de hashes y rechaza (fail-safe) artefactos que no coincidan."""

    def __init__(self, manifest_path: str | Path = MANIFEST):
        self.manifest_path = Path(manifest_path)
        self.entries: dict[str, dict] = {}
        try:
            data = json.loads(self.manifest_path.read_text(encoding="utf-8"))
            entries = data.get("artifacts", data) if isinstance(data, dict) else {}
            self.entries = {
                str(k).replace("/", "\\").lower(): (v if isinstance(v, dict) else {"sha256": str(v)})
                for k, v in entries.items()
            }
        except Exception:
            self.entries = {}

    def _lookup(self, path: str | Path) -> dict | None:
        p = str(Path(path).resolve()).replace("/", "\\").lower()
        if p in self.entries:
            return self.entries[p]
        # fallback por sufijo de ruta (p.ej. distinta unidad en tests)
        for k, v in self.entries.items():
            if p.endswith(k) or k.endswith(p.split("\\")[-1]):
                return v
        return None

    def verify(self, path: str | Path) -> tuple[bool, str]:
        p = Path(path)
        if not p.exists():
            return False, "missing"
        entry = self._lookup(p)
        if not entry or not entry.get("sha256"):
            return False, "not_in_manifest"
        try:
            actual = sha256_file(p)
        except Exception as exc:
            return False, f"read_error:{exc}"
        ok = actual.lower() == str(entry["sha256"]).lower()
        return ok, ("ok" if ok else "sha256_mismatch")

    def verify_all(self) -> dict:
        results = {}
        for k, v in self.entries.items():
            p = Path(k)
            if not p.exists():
                results[str(p)] = {"ok": False, "detail": "missing"}
                continue
            try:
                actual = sha256_file(p)
                ok = actual.lower() == str(v.get("sha256", "")).lower()
                results[str(p)] = {"ok": ok, "detail": "ok" if ok else "sha256_mismatch"}
            except Exception as exc:
                results[str(p)] = {"ok": False, "detail": str(exc)}
        return {
            "ok": bool(results) and all(x["ok"] for x in results.values()),
            "count": len(results),
            "failed": [k for k, v in results.items() if not v["ok"]],
            "details": results,
        }

    def require(self, path: str | Path) -> bool:
        ok, detail = self.verify(path)
        if not ok:
            return False
        return True
