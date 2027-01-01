"""Fortress XDR v4.5 - escaner de memoria viva RWX anti-fileless (solo lectura, compatible HVCI)."""
from __future__ import annotations

import ctypes
from ctypes import wintypes
import time
from dataclasses import dataclass, asdict

MAX_SCAN_BYTES = 16 * 1024 * 1024
PROCESS_QUERY_INFORMATION = 0x0400
PROCESS_VM_READ = 0x0010
MEM_COMMIT = 0x1000
MEM_PRIVATE = 0x20000
PAGE_EXECUTE_READWRITE = 0x40
PAGE_GUARD = 0x100
PAGE_NOACCESS = 0x01


class MEMORY_BASIC_INFORMATION(ctypes.Structure):
    _fields_ = [
        ("BaseAddress", ctypes.c_void_p),
        ("AllocationBase", ctypes.c_void_p),
        ("AllocationProtect", wintypes.DWORD),
        ("PartitionId", wintypes.WORD),
        ("RegionSize", ctypes.c_size_t),
        ("State", wintypes.DWORD),
        ("Protect", wintypes.DWORD),
        ("Type", wintypes.DWORD),
    ]


@dataclass
class RwxRegion:
    pid: int
    base: str
    size: int
    protect: int
    private: bool
    yara_hits: list[str]


def _kernel32():
    k = ctypes.WinDLL("kernel32", use_last_error=True)
    k.OpenProcess.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
    k.OpenProcess.restype = wintypes.HANDLE
    k.CloseHandle.argtypes = [wintypes.HANDLE]
    k.VirtualQueryEx.argtypes = [wintypes.HANDLE, ctypes.c_void_p, ctypes.POINTER(MEMORY_BASIC_INFORMATION), ctypes.c_size_t]
    k.VirtualQueryEx.restype = ctypes.c_size_t
    k.ReadProcessMemory.argtypes = [wintypes.HANDLE, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]
    k.ReadProcessMemory.restype = wintypes.BOOL
    return k


def scan_process(pid: int, yara_rules=None, max_bytes: int = MAX_SCAN_BYTES, timeout_s: float = 1.0) -> list[RwxRegion]:
    """Enumera regiones PAGE_EXECUTE_READWRITE privadas y aplica YARA en memoria (max 16 MB)."""
    k32 = _kernel32()
    h = k32.OpenProcess(PROCESS_QUERY_INFORMATION | PROCESS_VM_READ, False, int(pid))
    if not h:
        return []
    found: list[RwxRegion] = []
    mbi = MEMORY_BASIC_INFORMATION()
    addr = 0
    scanned = 0
    started = time.time()
    try:
        while k32.VirtualQueryEx(h, ctypes.c_void_p(addr), ctypes.byref(mbi), ctypes.sizeof(mbi)):
            base = int(mbi.BaseAddress or 0)
            size = int(mbi.RegionSize or 0)
            if size <= 0:
                break
            prot = int(mbi.Protect or 0)
            is_rwx = ((prot & 0xFF) == PAGE_EXECUTE_READWRITE) and not (prot & (PAGE_GUARD | PAGE_NOACCESS))
            if mbi.State == MEM_COMMIT and is_rwx and scanned < max_bytes:
                buf = ctypes.create_string_buffer(min(size, 1024 * 1024))
                read_n = ctypes.c_size_t(0)
                hits: list[str] = []
                if k32.ReadProcessMemory(h, ctypes.c_void_p(base), buf, len(buf), ctypes.byref(read_n)) and read_n.value:
                    scanned += int(read_n.value)
                    data = buf.raw[: int(read_n.value)]
                    if yara_rules is not None:
                        try:
                            remaining = max(0.05, timeout_s - (time.time() - started))
                            hits = [m.rule for m in yara_rules.match(data=data, timeout=remaining)]
                        except Exception:
                            hits = []
                found.append(
                    RwxRegion(
                        pid=int(pid),
                        base=hex(base),
                        size=size,
                        protect=prot,
                        private=(mbi.Type == MEM_PRIVATE),
                        yara_hits=hits,
                    )
                )
            addr = base + size
            if addr > 0x7FFFFFFFFFFF or scanned >= max_bytes or (time.time() - started) > timeout_s * 3:
                break
    finally:
        k32.CloseHandle(h)
    return found


def scan_pid_summary(pid: int, yara_rules=None) -> dict:
    try:
        regions = scan_process(pid, yara_rules=yara_rules)
        return {
            "pid": int(pid),
            "rwx_regions": len(regions),
            "private_rwx": sum(1 for r in regions if r.private),
            "yara_hits": sorted({h for r in regions for h in r.yara_hits}),
            "regions": [asdict(r) for r in regions[:20]],
            "available": True,
        }
    except Exception as exc:
        return {"pid": pid, "available": False, "error": str(exc)[:200], "rwx_regions": 0, "yara_hits": []}


def self_test() -> dict:
    """Escanea el propio proceso (sin privilegios extra) para validar el motor."""
    import os

    return scan_pid_summary(os.getpid())
