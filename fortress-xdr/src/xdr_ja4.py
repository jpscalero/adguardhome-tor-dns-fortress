"""Fortress XDR v4.5.1 - sensor JA4 pasivo en streaming sobre TShark (ClientHello TCP 443)."""
from __future__ import annotations

import hashlib
import os
import subprocess
import threading
import time
from pathlib import Path
from typing import Callable

from xdr_config import INTEL, log_event

TSHARK = r"C:\Program Files\Wireshark\tshark.exe"

# Mapeo offline minimo de huellas conocidas (se completa con ja4db si esta)
DEFAULT_KNOWN = {
    "t13d1516h2_8daaf6152771_b186095e22b6": "chrome",
    "t13d1516h2_8daaf6152771_e5627efa2ab1": "chrome",
    "t13d1715h2_5b57614c22b0_8d3a7e1c2f1a": "firefox",
    "t13d1516h2_8daaf6152771_02713d6af862": "chrome",
}


def _hex_prefix(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()[:12]


def compute_ja4(version: int, sni: str, ciphers: list[int], extensions: list[int], alpn: str = "") -> str:
    """Calcula JA4 segun la especificacion FoxIO (resumen determinista)."""
    if version == 0x0304:
        ver = "13"
    elif version == 0x0303:
        ver = "12"
    elif version == 0x0302:
        ver = "11"
    elif version == 0x0301:
        ver = "10"
    else:
        ver = "00"
    transport = "t"
    sni_flag = "d" if sni else "i"
    cipher_count = min(len(ciphers), 99)
    ext_count = min(len(extensions), 99)
    c_hex = ",".join(f"{c:04x}" for c in ciphers if not (c & 0x0F0F) == 0x0A0A)
    e_hex = ",".join(f"{e:04x}" for e in extensions if not (e & 0x0F0F) == 0x0A0A)
    c_hash = _hex_prefix(c_hex.encode()) if c_hex else "000000000000"
    e_hash = _hex_prefix(e_hex.encode() + alpn.encode()) if (e_hex or alpn) else "000000000000"
    return f"{transport}{ver}{sni_flag}{cipher_count:02d}{ext_count:02d}h2_{c_hash}_{e_hash}"


def load_known_fingerprints() -> dict:
    known = dict(DEFAULT_KNOWN)
    try:
        import sqlite3

        con = sqlite3.connect(f"file:{INTEL / 'rag_cyber.db'}?mode=ro", uri=True, timeout=1.0)
        for ja4, label in con.execute("SELECT ref, title FROM docs WHERE source='ja4db' LIMIT 5000"):
            if ja4:
                known[str(ja4)] = str(label)
        con.close()
    except Exception:
        pass
    return known


class Ja4Sensor:
    def __init__(self, iface: str | None = None, on_event: Callable[[dict], None] | None = None):
        self.iface = iface or self._detect_iface()
        self.known = load_known_fingerprints()
        self.on_event = on_event
        self._stop = threading.Event()
        self._thread: threading.Thread | None = None
        self._proc: subprocess.Popen | None = None
        self._lock = threading.RLock()
        self.seen: list[dict] = []
        self.errors = 0

    @staticmethod
    def _detect_iface() -> str:
        if not Path(TSHARK).exists():
            return ""
        try:
            out = subprocess.run(
                [TSHARK, "-D"], capture_output=True, text=True, timeout=15, errors="ignore"
            ).stdout
            best = ""
            for line in out.splitlines():
                low = line.lower()
                if "loopback" in low or "etwdump" in low:
                    continue
                if ("(wi-fi)" in low or "(ethernet)" in low) and not best:
                    best = line.split(".", 1)[0].strip()
            if not best:
                for line in out.splitlines():
                    low = line.lower()
                    if "loopback" not in low and "etwdump" not in low and ("wi-fi" in low or "ethernet" in low):
                        best = line.split(".", 1)[0].strip()
                        break
            if not best:
                for line in out.splitlines():
                    if "loopback" not in line.lower() and "etwdump" not in line.lower():
                        best = line.split(".", 1)[0].strip()
                        break
            return best
        except Exception:
            return ""

    def available(self) -> bool:
        return Path(TSHARK).exists() and bool(self.iface)

    def _build_stream_cmd(self) -> list[str]:
        return [
            TSHARK,
            "-i",
            self.iface,
            "-l",  # line-buffered stdout (critico en Windows para evitar bloqueo)
            "-n",  # sin resolucion DNS inversa
            "-Q",  # stderr silencioso salvo errores reales
            "-f",
            "tcp port 443",
            "-Y",
            "tls.handshake.type == 1",
            "-T",
            "fields",
            "-e",
            "tcp.stream",
            "-e",
            "tls.handshake.version",
            "-e",
            "tls.handshake.extensions_server_name",
            "-e",
            "tls.handshake.ciphersuite",
            "-e",
            "tls.handshake.extension.type",
            "-e",
            "ip.dst",
            "-E",
            "separator=|",
        ]

    def parse_line(self, line: str) -> dict | None:
        parts = line.strip().split("|")
        if len(parts) < 5:
            return None
        stream = parts[0]
        try:
            ver = int(parts[1], 16) if parts[1] else 0
        except ValueError:
            ver = 0
        sni = parts[2]
        ciphers = []
        for c in parts[3].split(","):
            try:
                ciphers.append(int(c, 16))
            except ValueError:
                pass
        exts = []
        for e in parts[4].split(","):
            try:
                exts.append(int(e, 16))
            except ValueError:
                pass
        dst_ip = parts[5] if len(parts) > 5 else ""
        ja4 = compute_ja4(ver, sni, ciphers, exts)
        label = self.known.get(ja4, "unknown")
        is_malicious = any(
            kw in label.lower()
            for kw in ("cobalt", "sliver", "metasploit", "malware", "c2", "stealer", "rat", "botnet")
        )
        return {
            "type": "ja4",
            "stream": stream,
            "version": f"{ver:04x}",
            "sni_present": bool(sni),
            "dst_ip": dst_ip,
            "ja4": ja4,
            "known": ja4 in self.known,
            "label": label,
            "malicious": is_malicious,
            "ts": time.time(),
        }

    def _record_row(self, row: dict) -> None:
        with self._lock:
            self.seen.append(row)
            if len(self.seen) > 500:
                self.seen = self.seen[-500:]
        if self.on_event is not None:
            try:
                self.on_event(row)
            except Exception:
                pass

    def _kill_proc(self) -> None:
        with self._lock:
            p = self._proc
            self._proc = None
        if p is not None and p.poll() is None:
            try:
                p.terminate()
                try:
                    p.wait(timeout=3)
                except Exception:
                    p.kill()
            except Exception:
                pass

    def status(self) -> dict:
        with self._lock:
            running = self._proc is not None and self._proc.poll() is None
            return {
                "available": self.available(),
                "running": running,
                "iface": self.iface,
                "seen_count": len(self.seen),
                "errors": self.errors,
            }

    def start(self, interval: int = 10, duration: int = 5) -> None:
        if not self.available():
            log_event("ja4", "TShark o interfaz no disponible; sensor JA4 inactivo")
            return
        self._stop.clear()

        def _loop():
            backoff = 5
            creation = 0x08000000 if os.name == "nt" else 0
            while not self._stop.is_set():
                try:
                    cmd = self._build_stream_cmd()
                    p = subprocess.Popen(
                        cmd,
                        stdout=subprocess.PIPE,
                        stderr=subprocess.PIPE,
                        text=True,
                        errors="ignore",
                        bufsize=1,
                        creationflags=creation,
                    )
                    with self._lock:
                        self._proc = p
                    backoff = 5
                    assert p.stdout is not None
                    for line in p.stdout:
                        if self._stop.is_set():
                            break
                        row = self.parse_line(line)
                        if row is not None:
                            self._record_row(row)
                    rc = p.wait(timeout=3) if p.poll() is None else p.returncode
                    if not self._stop.is_set():
                        self.errors += 1
                        err_txt = ""
                        try:
                            err_txt = (p.stderr.read() if p.stderr else "").strip()[:180]
                        except Exception:
                            pass
                        log_event("ja4", f"tshark stream finalizo rc={rc} {err_txt}; reinicio en {backoff}s")
                except Exception as exc:
                    if not self._stop.is_set():
                        self.errors += 1
                        log_event("ja4", f"stream error: {exc}")
                finally:
                    self._kill_proc()
                if not self._stop.is_set():
                    self._stop.wait(backoff)
                    backoff = min(backoff * 2, 30)

        self._thread = threading.Thread(target=_loop, daemon=True, name="ja4-sensor")
        self._thread.start()
        log_event("ja4", f"sensor streaming iniciado en iface {self.iface}")

    def stop(self) -> None:
        self._stop.set()
        self._kill_proc()
