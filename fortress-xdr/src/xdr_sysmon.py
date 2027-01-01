"""Fortress XDR v4.5.1 - lector incremental nativo (wevtapi.dll) de Sysmon, PowerShell y Security."""
from __future__ import annotations

import ctypes
import ipaddress
import json
import os
import re
import time
import xml.etree.ElementTree as ET
from collections import OrderedDict
from ctypes import wintypes
from pathlib import Path

from xdr_config import DATA, log_event

BOOKMARK = DATA / "sysmon_bookmark.json"

SYSMON_CHANNEL = "Microsoft-Windows-Sysmon/Operational"
PS_CHANNEL = "Microsoft-Windows-PowerShell/Operational"
SEC_CHANNEL = "Security"
SYS_CHANNEL = "System"

# Flags Win32 wevtapi.dll
EVT_QUERY_CHANNEL_PATH = 0x1
EVT_QUERY_FORWARD_DIRECTION = 0x100
EVT_QUERY_REVERSE_DIRECTION = 0x200
EVT_RENDER_EVENT_XML = 1
ERROR_NO_MORE_ITEMS = 259
ERROR_INSUFFICIENT_BUFFER = 122

_SUSPICIOUS_PROC_RE = re.compile(
    r"(-enc|-encodedcommand|frombase64string|downloadstring|iex\s*\(|certutil.*urlcache|bitsadmin|mshta|regsvr32|wmic.*call\s+create|vssadmin.*delete|cipher\s+/w)",
    re.IGNORECASE,
)
_SUSPICIOUS_PS_RE = re.compile(
    r"(-enc\b|-encodedcommand|frombase64string|downloadstring|invoke-expression|\biex\s*\(|amsiutils|amsiinitfailed|virtualalloc|reflection\.assembly)",
    re.IGNORECASE,
)

_WEVTAPI = None


def _get_wevtapi():
    global _WEVTAPI
    if _WEVTAPI is not None:
        return _WEVTAPI
    if os.name != "nt":
        return None
    dll = ctypes.WinDLL("wevtapi", use_last_error=True)
    dll.EvtQuery.argtypes = [
        wintypes.HANDLE,
        wintypes.LPCWSTR,
        wintypes.LPCWSTR,
        wintypes.DWORD,
    ]
    dll.EvtQuery.restype = wintypes.HANDLE
    dll.EvtNext.argtypes = [
        wintypes.HANDLE,
        wintypes.DWORD,
        ctypes.POINTER(wintypes.HANDLE),
        wintypes.DWORD,
        wintypes.DWORD,
        ctypes.POINTER(wintypes.DWORD),
    ]
    dll.EvtNext.restype = wintypes.BOOL
    dll.EvtRender.argtypes = [
        wintypes.HANDLE,
        wintypes.HANDLE,
        wintypes.DWORD,
        wintypes.DWORD,
        ctypes.c_void_p,
        ctypes.POINTER(wintypes.DWORD),
        ctypes.POINTER(wintypes.DWORD),
    ]
    dll.EvtRender.restype = wintypes.BOOL
    dll.EvtClose.argtypes = [wintypes.HANDLE]
    dll.EvtClose.restype = wintypes.BOOL
    _WEVTAPI = dll
    return dll


def parse_sysmon_query_results(raw: str | None) -> list[str]:
    """Extrae direcciones IPv4/IPv6 limpias del campo QueryResults de Sysmon 22."""
    if not raw:
        return []
    ips: list[str] = []
    seen: set[str] = set()
    for part in str(raw).split(";"):
        tok = part.strip()
        if not tok:
            continue
        # Ignorar registros CNAME/alias tipo "type: 5 host.example.com"
        if tok.lower().startswith("type:"):
            continue
        if tok.lower().startswith("::ffff:"):
            tok = tok[7:]
        try:
            addr = ipaddress.ip_address(tok)
            if isinstance(addr, ipaddress.IPv6Address) and addr.ipv4_mapped is not None:
                norm = str(addr.ipv4_mapped)
            else:
                norm = str(addr)
            if norm not in seen:
                seen.add(norm)
                ips.append(norm)
        except ValueError:
            continue
    return ips


def parse_event_xml(xml_text: str) -> dict | None:
    """Parsea el XML de un evento de Windows Event Log a dict compacto."""
    try:
        root = ET.fromstring(xml_text)
    except Exception:
        return None
    ns = ""
    if root.tag.startswith("{"):
        ns = root.tag.split("}", 1)[0] + "}"
    sys_el = root.find(f"{ns}System")
    if sys_el is None:
        return None
    eid_el = sys_el.find(f"{ns}EventID")
    rid_el = sys_el.find(f"{ns}EventRecordID")
    tc_el = sys_el.find(f"{ns}TimeCreated")
    try:
        eid = int(eid_el.text) if eid_el is not None and eid_el.text else 0
    except ValueError:
        eid = 0
    try:
        rid = int(rid_el.text) if rid_el is not None and rid_el.text else 0
    except ValueError:
        rid = 0
    ts = tc_el.attrib.get("SystemTime", "") if tc_el is not None else ""
    data: dict[str, str] = {}
    ed_el = root.find(f"{ns}EventData")
    if ed_el is not None:
        for d in ed_el.findall(f"{ns}Data"):
            name = d.attrib.get("Name")
            if name:
                data[name] = d.text or ""
    return {"RecordId": rid, "Id": eid, "Time": ts, "Data": data}


def _render_handle_xml(dll, h_ev) -> str | None:
    buf_used = wintypes.DWORD(0)
    prop_count = wintypes.DWORD(0)
    # Primera llamada para conocer el tamano exacto
    ok = dll.EvtRender(None, h_ev, EVT_RENDER_EVENT_XML, 0, None, ctypes.byref(buf_used), ctypes.byref(prop_count))
    err = ctypes.get_last_error()
    if not ok and err != ERROR_INSUFFICIENT_BUFFER:
        return None
    size = int(buf_used.value)
    if size <= 0 or size > 2 * 1024 * 1024:
        return None
    buf = ctypes.create_unicode_buffer(size // 2 + 2)
    ok = dll.EvtRender(
        None,
        h_ev,
        EVT_RENDER_EVENT_XML,
        ctypes.sizeof(buf),
        buf,
        ctypes.byref(buf_used),
        ctypes.byref(prop_count),
    )
    if not ok:
        return None
    return buf.value


class LruCache:
    def __init__(self, maxsize: int = 2048):
        self.maxsize = maxsize
        self.data: OrderedDict = OrderedDict()

    def get(self, key):
        if key in self.data:
            self.data.move_to_end(key)
            return self.data[key]
        return None

    def put(self, key, value):
        self.data[key] = value
        self.data.move_to_end(key)
        if len(self.data) > self.maxsize:
            self.data.popitem(last=False)


class SysmonReader:
    def __init__(self):
        self.domain_cache = LruCache()
        self.bookmark = self._load_bookmark()
        self._last_err_ts: dict[str, float] = {}

    def _log_err_once(self, key: str, msg: str) -> None:
        now = time.time()
        if now - self._last_err_ts.get(key, 0.0) >= 60.0:
            self._last_err_ts[key] = now
            log_event("sysmon", msg)

    def _load_bookmark(self) -> dict:
        try:
            return json.loads(BOOKMARK.read_text(encoding="utf-8"))
        except Exception:
            return {}

    def _save_bookmark(self) -> None:
        try:
            BOOKMARK.parent.mkdir(parents=True, exist_ok=True)
            tmp = BOOKMARK.with_suffix(".json.tmp")
            tmp.write_text(json.dumps(self.bookmark), encoding="utf-8")
            os.replace(tmp, BOOKMARK)
        except Exception as exc:
            self._log_err_once("save_bm", f"error guardando bookmark: {exc}")

    def _latest_record_id(self, channel: str) -> int:
        """Obtiene el EventRecordID mas reciente del canal sin leer el historial completo."""
        dll = _get_wevtapi()
        if dll is None:
            return 0
        hq = dll.EvtQuery(None, channel, "*", EVT_QUERY_CHANNEL_PATH | EVT_QUERY_REVERSE_DIRECTION)
        if not hq:
            err = ctypes.get_last_error()
            self._log_err_once(f"init:{channel}", f"EvtQuery reverse fallo canal={channel} err={err}")
            return 0
        try:
            arr = (wintypes.HANDLE * 1)()
            returned = wintypes.DWORD(0)
            if not dll.EvtNext(hq, 1, arr, 2000, 0, ctypes.byref(returned)) or returned.value == 0:
                return 0
            try:
                xml_text = _render_handle_xml(dll, arr[0])
                parsed = parse_event_xml(xml_text) if xml_text else None
                return int(parsed.get("RecordId") or 0) if parsed else 0
            finally:
                dll.EvtClose(arr[0])
        finally:
            dll.EvtClose(hq)

    def _query(self, channel: str, record_id: int, max_events: int) -> list[dict]:
        """Consulta nativa wevtapi.dll usando EventRecordID (cero subprocesos PowerShell)."""
        dll = _get_wevtapi()
        if dll is None:
            return []
        xpath = f"*[System[EventRecordID>{int(record_id)}]]"
        hq = dll.EvtQuery(None, channel, xpath, EVT_QUERY_CHANNEL_PATH | EVT_QUERY_FORWARD_DIRECTION)
        if not hq:
            err = ctypes.get_last_error()
            self._log_err_once(f"q:{channel}", f"EvtQuery fallo canal={channel} err={err}")
            return []
        out: list[dict] = []
        try:
            remaining = max(1, int(max_events))
            while remaining > 0:
                batch_sz = min(remaining, 32)
                arr = (wintypes.HANDLE * batch_sz)()
                returned = wintypes.DWORD(0)
                ok = dll.EvtNext(hq, batch_sz, arr, 1000, 0, ctypes.byref(returned))
                n = int(returned.value)
                if not ok:
                    err = ctypes.get_last_error()
                    if err != ERROR_NO_MORE_ITEMS and n == 0:
                        self._log_err_once(f"next:{channel}", f"EvtNext fallo canal={channel} err={err}")
                    if n == 0:
                        break
                for i in range(n):
                    h_ev = arr[i]
                    try:
                        xml_text = _render_handle_xml(dll, h_ev)
                        if xml_text:
                            parsed = parse_event_xml(xml_text)
                            if parsed is not None:
                                out.append(parsed)
                    finally:
                        dll.EvtClose(h_ev)
                remaining -= n
                if n < batch_sz:
                    break
        finally:
            dll.EvtClose(hq)
        out.sort(key=lambda r: int(r.get("RecordId") or 0))
        return out

    def poll(self, max_events: int = 80) -> list[dict]:
        events: list[dict] = []
        events.extend(self._poll_channel("sysmon", SYSMON_CHANNEL, max_events))
        events.extend(self._poll_channel("powershell", PS_CHANNEL, 20))
        events.extend(self._poll_channel("security", SEC_CHANNEL, 20))
        events.extend(self._poll_channel("system", SYS_CHANNEL, 20))
        self._save_bookmark()
        return events

    def _poll_channel(self, key: str, channel: str, max_events: int) -> list[dict]:
        last = int(self.bookmark.get(key, 0) or 0)
        if last <= 0:
            latest = self._latest_record_id(channel)
            if latest > 0:
                # Para Sysmon retroceder 15 eventos para capturar actividad reciente al arrancar;
                # en Security/System/PowerShell arrancar en vivo sin ingerir millones de registros historicos.
                last = max(0, latest - 15) if key == "sysmon" else latest
                self.bookmark[key] = last
        raw = self._query(channel, last, max_events)
        out = []
        for r in raw:
            rid = int(r.get("RecordId") or 0)
            if rid <= last:
                continue
            last = rid
            out.append(self._normalize(key, int(r.get("Id") or 0), rid, r.get("Time"), r.get("Data") or {}))
        self.bookmark[key] = last
        return out

    def _normalize(self, source: str, eid: int, rid: int, ts: str, data: dict) -> dict:
        ev = {"source": source, "event_id": eid, "record_id": rid, "ts_raw": ts, "data": data}
        if source == "sysmon":
            if eid == 1:
                image = data.get("Image", "")
                cmd = data.get("CommandLine", "") or ""
                ev.update(
                    {
                        "type": "process",
                        "pid": data.get("ProcessId"),
                        "image": image,
                        "cmdline": cmd,
                        "parent": data.get("ParentImage"),
                        "suspicious_cmd": bool(_SUSPICIOUS_PROC_RE.search(cmd)),
                    }
                )
            elif eid == 3:
                ev.update(
                    {
                        "type": "network",
                        "pid": data.get("ProcessId"),
                        "image": data.get("Image"),
                        "ip": data.get("DestinationIp"),
                        "port": data.get("DestinationPort"),
                        "initiated": str(data.get("Initiated", "")).lower() == "true",
                    }
                )
            elif eid == 22:
                dom = data.get("QueryName", "")
                resolved_ips = parse_sysmon_query_results(data.get("QueryResults"))
                ev.update(
                    {
                        "type": "dns",
                        "pid": data.get("ProcessId"),
                        "image": data.get("Image"),
                        "domain": dom,
                        "query_status": data.get("QueryStatus"),
                        "resolved_ips": resolved_ips,
                    }
                )
                self.domain_cache.put(
                    dom.lower(),
                    {
                        "pid": data.get("ProcessId"),
                        "image": data.get("Image"),
                        "query_status": data.get("QueryStatus"),
                        "resolved_ips": resolved_ips,
                    },
                )
            elif eid == 11:
                ev.update(
                    {
                        "type": "file",
                        "pid": data.get("ProcessId"),
                        "image": data.get("Image"),
                        "path": data.get("TargetFilename"),
                    }
                )
            elif eid in (12, 13, 14):
                ev.update(
                    {
                        "type": "registry",
                        "pid": data.get("ProcessId"),
                        "image": data.get("Image"),
                        "key": data.get("TargetObject"),
                    }
                )
            elif eid == 10:
                ev.update(
                    {
                        "type": "process_access",
                        "pid": data.get("SourceProcessId"),
                        "image": data.get("SourceImage"),
                        "target": data.get("TargetImage"),
                        "granted": data.get("GrantedAccess"),
                    }
                )
            elif eid == 8:
                ev.update(
                    {
                        "type": "remote_thread",
                        "pid": data.get("SourceProcessId"),
                        "image": data.get("SourceImage"),
                        "target": data.get("TargetImage"),
                    }
                )
        elif source == "powershell" and eid == 4104:
            script = data.get("ScriptBlockText", "") or ""
            ev.update(
                {
                    "type": "scriptblock",
                    "script": script[:4000],
                    "suspicious_cmd": bool(_SUSPICIOUS_PS_RE.search(script)),
                }
            )
        elif source == "security":
            if eid == 4625:
                ev.update({"type": "logon_failed", "user": data.get("TargetUserName"), "ip": data.get("IpAddress")})
            elif eid == 4698:
                ev.update({"type": "scheduled_task_created", "user": data.get("SubjectUserName")})
            elif eid == 1102:
                ev.update({"type": "log_cleared", "user": data.get("SubjectUserName")})
        elif source == "system" and eid == 7045:
            ev.update({"type": "service_installed", "service": data.get("ServiceName"), "image": data.get("ImagePath")})
        return ev
