"""Fortress XDR v4.5 - generador de plantillas .wsb efimeras (Windows Sandbox)."""
from __future__ import annotations

import html
import time
from pathlib import Path

SANDBOX_DIR = Path(r"C:\FortressXDR\sandbox")


def generate_wsb(sample_path: str, name: str | None = None, readonly: bool = True) -> Path:
    """Crea un .wsb con Networking=Disable y carpeta de muestra solo lectura."""
    SANDBOX_DIR.mkdir(parents=True, exist_ok=True)
    safe = "".join(ch for ch in (name or "sample") if ch.isalnum() or ch in "-_") or "sample"
    out = SANDBOX_DIR / f"{safe}-{time.strftime('%Y%m%d-%H%M%S')}.wsb"
    sample = Path(sample_path)
    host_dir = str(sample.parent) if sample.exists() else str(SANDBOX_DIR)
    ro = "true" if readonly else "false"
    xml = f'''<Configuration>
  <Networking>Disable</Networking>
  <MappedFolders>
    <MappedFolder>
      <HostFolder>{html.escape(host_dir)}</HostFolder>
      <SandboxFolder>C:\\Samples</SandboxFolder>
      <ReadOnly>{ro}</ReadOnly>
    </MappedFolder>
  </MappedFolders>
  <LogonCommand>
    <Command>cmd.exe /c echo Muestra: {html.escape(sample.name)} (ejecucion manual, red deshabilitada, carpeta solo lectura)</Command>
  </LogonCommand>
</Configuration>
'''
    out.write_text(xml, encoding="utf-8")
    return out


def status() -> dict:
    try:
        SANDBOX_DIR.mkdir(parents=True, exist_ok=True)
        count = len(list(SANDBOX_DIR.glob("*.wsb")))
    except Exception:
        count = 0
    return {"available": True, "dir": str(SANDBOX_DIR), "templates": count}
