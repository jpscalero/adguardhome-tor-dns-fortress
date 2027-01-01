"""Tests de integracion en vivo para Fortress XDR v4.5.1 (wevtapi, DNS bypass, memscan, JA4 streaming)."""
from __future__ import annotations

import inspect
import sys
import time
from pathlib import Path

SRC = Path(__file__).resolve().parent.parent / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))


def test_parse_sysmon_query_results_extracts_ipv4_ipv6_and_strips_cnames():
    from xdr_sysmon import parse_sysmon_query_results

    raw = "type: 5 edge-microsoft-com.ax-0002.ax-msedge.net;type: 5 ax-0002.ax-msedge.net;150.171.28.11;::ffff:150.171.27.11;2606:4700::1;150.171.28.11;"
    ips = parse_sysmon_query_results(raw)
    assert ips == ["150.171.28.11", "150.171.27.11", "2606:4700::1"]
    assert parse_sysmon_query_results("") == []


def test_sysmon_reader_uses_event_record_id_and_no_powershell():
    import xdr_sysmon

    src = inspect.getsource(xdr_sysmon)
    assert "EventRecordID>" in src
    assert "RecordID >" not in src
    assert "powershell.exe" not in src


def test_daemon_wires_dns_bypass_on_dns_and_network_events(monkeypatch):
    import xdr_daemon
    from xdr_dns_bypass import DnsBypassDetector
    from xdr_graph import TemporalGraph
    from xdr_server import XdrState

    state = XdrState()
    state.graph = TemporalGraph()
    state.dns_bypass = DnsBypassDetector()
    monkeypatch.setattr(state, "add_incident", lambda inc: state.incidents.append(inc))
    state.incidents = []

    # 1) Con DNS previo resuelto (Sysmon 22 -> resolved_ips), conexion a esa IP NO genera bypass
    xdr_daemon.process_event(
        state,
        {"type": "dns", "pid": "4242", "domain": "example.com", "resolved_ips": ["93.184.216.34"]},
    )
    assert state.dns_bypass.status()["dns_cache"] == 1
    xdr_daemon.process_event(
        state,
        {"type": "network", "pid": "4242", "ip": "93.184.216.34", "image": r"C:\Apps\app.exe"},
    )
    assert state.dns_bypass.status()["alerts"] == 0

    # 2) Conexion a IP publica SIN DNS previo SI genera DNS_BYPASS_DETECTED e incidente
    xdr_daemon.process_event(
        state,
        {"type": "network", "pid": "4242", "ip": "198.51.100.77", "image": r"C:\Temp\dropper.exe"},
    )
    assert state.dns_bypass.status()["alerts"] == 1
    assert any(i.get("type") == "dns_bypass" and i.get("ip") == "198.51.100.77" for i in state.incidents)


def test_server_modules_status_live_dns_bypass_and_nonblocking():
    import xdr_server
    from xdr_dns_bypass import DnsBypassDetector

    prev = xdr_server.STATE
    try:
        st = xdr_server.XdrState()
        st.dns_bypass = DnsBypassDetector()
        xdr_server.STATE = st
        t0 = time.perf_counter()
        m1 = xdr_server._modules_status()
        elapsed = time.perf_counter() - t0
        assert elapsed < 1.0, f"_modules_status no debe bloquearse ({elapsed:.2f}s)"
        assert m1["dns_bypass"]["dns_cache"] == 0
        st.dns_bypass.note_dns("203.0.113.10", pid="777")
        m2 = xdr_server._modules_status()
        assert m2["dns_bypass"]["dns_cache"] == 1
    finally:
        xdr_server.STATE = prev


def test_ja4_streaming_parser_and_malicious_detection():
    from xdr_ja4 import Ja4Sensor

    seen = []
    sensor = Ja4Sensor(iface="5", on_event=lambda row: seen.append(row))
    cmd = sensor._build_stream_cmd()
    assert "-l" in cmd and "-n" in cmd and "-Q" in cmd
    assert "-a" not in cmd

    row = sensor.parse_line("1|0x0303|example.com|0x1301,0x1302|0,10,11|93.184.216.34")
    assert row is not None
    assert row["type"] == "ja4"
    assert row["sni_present"] is True
    assert row["dst_ip"] == "93.184.216.34"
    sensor._record_row(row)
    assert len(seen) == 1
    sensor.stop()


def test_graph_ignores_benign_browsing_and_dedups_kill_chains():
    from xdr_graph import TemporalGraph

    g = TemporalGraph()
    now = time.time()
    # Navegador normal con dominios benignos (score=0), IPs y JA4 conocido -> 0 kill chains
    g.ingest({"type": "process", "pid": 900, "image": r"C:\Program Files\Brave\brave.exe", "ts": now})
    g.ingest({"type": "dns", "pid": 900, "domain": "wikipedia.org", "score": 0, "ts": now})
    g.ingest({"type": "dns", "pid": 900, "domain": "github.com", "score": 0, "ts": now})
    g.ingest({"type": "network", "pid": 900, "ip": "140.82.121.4", "ts": now})
    g.ingest({"type": "ja4", "ja4": "t13d1516h2_8daaf6152771_b186095e22b6", "known": True, "malicious": False, "ts": now})
    f_benign = g.ingest({"type": "file", "pid": 900, "path": r"C:\Users\test\Downloads\readme.txt", "ts": now})
    assert f_benign == []
    # Evento no relacionado no re-emite una kill chain ya reportada
    g.ingest({"type": "process", "pid": 901, "image": r"C:\tmp\dropper.exe", "ts": now})
    g.ingest({"type": "dns", "pid": 901, "domain": "x7f2k9q1m4z8.xyz", "score": 85, "ts": now})
    g.ingest({"type": "dns", "pid": 901, "domain": "z9a1b2c3d4e5.top", "score": 88, "ts": now})
    g.ingest({"type": "network", "pid": 901, "ip": "203.0.113.9", "asn": 64500, "ts": now})
    f1 = g.ingest({"type": "registry", "pid": 901, "key": r"HKLM\Software\Microsoft\Windows\CurrentVersion\Run\x", "ts": now})
    assert any(x["kind"] == "kill_chain_multi_step" for x in f1)
    # Nuevo proceso benigno distinto no debe re-disparar la misma kill chain de pid 901
    f2 = g.ingest({"type": "process", "pid": 902, "image": r"C:\Windows\System32\notepad.exe", "ts": now})
    assert not any(x.get("process") == "proc:901" for x in f2)
