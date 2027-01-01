"""Fortress XDR v4.1 - lector incremental de Snort alert.ids."""
from __future__ import annotations

import json
import re
from pathlib import Path

from xdr_config import DATA

ALERT_FILE = Path(r"C:\Snort\log\alert.ids")
OFFSET_FILE = DATA / "snort_offset.json"
IGNORED_SIDS = {"1000060", "1000010"}

ALERT_RE = re.compile(
    r"\[(?P<gid>\d+):(?P<sid>\d+):(?P<rev>\d+)\]\s+(?P<msg>.*?)\s+\[Classification:\s*(?P<cls>.*?)\]\s+\[Priority:\s*(?P<prio>\d+)\]"
)
IP_RE = re.compile(r"\{TCP\}\s+(?P<src>\S+?):(?P<sport>\d+)\s+->\s+(?P<dst>\S+?):(?P<dport>\d+)")


class SnortReader:
    def __init__(self):
        self.offset = self._load_offset()

    def _load_offset(self) -> int:
        try:
            return int(json.loads(OFFSET_FILE.read_text(encoding="utf-8")).get("offset", 0))
        except Exception:
            return 0

    def _save_offset(self) -> None:
        try:
            OFFSET_FILE.parent.mkdir(parents=True, exist_ok=True)
            OFFSET_FILE.write_text(json.dumps({"offset": self.offset}), encoding="utf-8")
        except Exception:
            pass

    def poll(self, max_lines: int = 500) -> list[dict]:
        if not ALERT_FILE.exists():
            return []
        try:
            size = ALERT_FILE.stat().st_size
            if size < self.offset:
                self.offset = 0
            if size == self.offset:
                return []
            with ALERT_FILE.open("rb") as fh:
                fh.seek(self.offset)
                chunk = fh.read(1024 * 1024)
            if not chunk:
                return []
            # Solo avanzar hasta el ultimo salto de linea para no partir alertas
            last_nl = chunk.rfind(b"\n")
            if last_nl < 0:
                return []
            complete = chunk[: last_nl + 1]
            self.offset += len(complete)
            self._save_offset()
            text = complete.decode("utf-8", "ignore")
        except Exception:
            return []
        events = []
        for line in text.splitlines()[:max_lines]:
            m = ALERT_RE.search(line)
            if not m:
                continue
            sid = m.group("sid")
            if sid in IGNORED_SIDS:
                continue
            ipm = IP_RE.search(line)
            ev = {
                "type": "alert",
                "source": "snort",
                "sid": sid,
                "gid": m.group("gid"),
                "msg": m.group("msg").strip(),
                "classification": m.group("cls").strip(),
                "priority": int(m.group("prio")),
                "src_ip": ipm.group("src") if ipm else "",
                "dst_ip": ipm.group("dst") if ipm else "",
                "dport": int(ipm.group("dport")) if ipm else 0,
            }
            events.append(ev)
        return events
