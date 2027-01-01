"""Tests unitarios de Fortress XDR v4.1 con mocks (sin red, sin admin)."""
from __future__ import annotations

import importlib
import json
import os
import sqlite3
import sys
import tempfile
import time
import types
from pathlib import Path

import pytest

SRC = Path(__file__).resolve().parent.parent / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))


def test_config_token_and_salt(tmp_path, monkeypatch):
    import xdr_config

    monkeypatch.setattr(xdr_config, "ROOT", tmp_path)
    monkeypatch.setattr(xdr_config, "CONFIG", tmp_path / "config")
    monkeypatch.setattr(xdr_config, "DATA", tmp_path / "data")
    monkeypatch.setattr(xdr_config, "LOGS", tmp_path / "logs")
    monkeypatch.setattr(xdr_config, "MODELS", tmp_path / "models")
    monkeypatch.setattr(xdr_config, "ONNX", tmp_path / "models" / "onnx")
    monkeypatch.setattr(xdr_config, "LLM", tmp_path / "models" / "llm")
    monkeypatch.setattr(xdr_config, "LORA", tmp_path / "models" / "lora")
    monkeypatch.setattr(xdr_config, "INTEL", tmp_path / "intel")
    monkeypatch.setattr(xdr_config, "RULES", tmp_path / "rules")
    monkeypatch.setattr(xdr_config, "EVAL", tmp_path / "eval")
    monkeypatch.setattr(xdr_config, "_SALT_FILE", tmp_path / "config" / "hmac.salt")
    tok = xdr_config.get_token(create=True)
    assert len(tok) >= 32
    assert xdr_config.get_token(create=False) == tok
    salt = xdr_config.get_salt()
    assert len(salt) >= 32
    assert xdr_config.get_salt() == salt


def test_graph_kill_chain_detection():
    from xdr_graph import TemporalGraph

    g = TemporalGraph()
    now = time.time()
    g.ingest({"type": "process", "pid": 100, "image": "C:\\tmp\\a.exe", "parent": 50, "ts": now})
    g.ingest({"type": "dns", "pid": 100, "domain": "abc123dga1xyz.com", "score": 80, "ts": now})
    g.ingest({"type": "dns", "pid": 100, "domain": "abc123dga2xyz.net", "score": 82, "ts": now})
    g.ingest({"type": "network", "pid": 100, "ip": "203.0.113.9", "asn": 64500, "ts": now})
    g.ingest({"type": "registry", "pid": 100, "key": "HKLM\\Software\\Microsoft\\Windows\\CurrentVersion\\Run\\x", "ts": now})
    f = g.ingest({"type": "alert", "pid": 100, "sid": "1000001", "ts": now})
    kinds = {x["kind"] for x in f}
    assert "kill_chain_multi_step" in kinds
    snap = g.snapshot()
    assert snap["nodes"] > 0 and snap["edges"] > 0


def test_encoders_and_features():
    from xdr_engines import encode_domain, domain_lexical_features, tunnel_features, tunnel_features as tf, MAX_DOMAIN_LEN

    ids = encode_domain("google.com")
    assert len(ids) == MAX_DOMAIN_LEN
    assert ids[0] > 0
    lex = domain_lexical_features("google.com")
    assert len(lex) == 7
    tun = tf("a" * 50 + ".example.net")
    assert len(tun) == 18
    assert tunnel_features("a.com")[0] < tun[0]


def test_snort_reader_ignores_noise(tmp_path, monkeypatch):
    import xdr_snort

    alert = tmp_path / "alert.ids"
    alert.write_text(
        "[**] [1:1000060:1] ruido mDNS [**]\n"
        "[**] [1:1000200:3] ET POLICY Suspicious [**] [Classification: Misc activity] [Priority: 3] {TCP} 10.0.0.2:1234 -> 203.0.113.4:443\n",
        encoding="utf-8",
    )
    monkeypatch.setattr(xdr_snort, "ALERT_FILE", alert)
    monkeypatch.setattr(xdr_snort, "OFFSET_FILE", tmp_path / "off.json")
    r = xdr_snort.SnortReader()
    evs = r.poll()
    assert len(evs) == 1
    assert evs[0]["sid"] == "1000200"
    assert evs[0]["dst_ip"] == "203.0.113.4"
    # segunda lectura no duplica
    assert r.poll() == []


def test_ja4_format():
    from xdr_ja4 import compute_ja4

    fp = compute_ja4(0x0303, "example.com", [0x1301, 0x1302, 0xC02F], [0, 10, 11, 35, 16])
    assert fp.startswith("t12d0305h2_")
    assert len(fp.split("_")[1]) == 12


def test_llm_parse_and_ram_guard(monkeypatch):
    from xdr_llm_orchestrator import LlmOrchestrator

    assert LlmOrchestrator._parse_json('{"a":1}') == {"a": 1}
    assert LlmOrchestrator._parse_json('texto {"b":2} fin') == {"b": 2}
    assert LlmOrchestrator._parse_json("nada") is None


def test_server_auth_and_health(monkeypatch, tmp_path):
    import xdr_config
    import xdr_server

    monkeypatch.setattr(xdr_config, "API_PORT", 18999)
    monkeypatch.setattr(xdr_server, "API_PORT", 18999)
    monkeypatch.setattr(xdr_server, "DATA", tmp_path)
    monkeypatch.setattr(xdr_server, "get_salt", lambda: b"s" * 32)
    monkeypatch.setattr(xdr_server, "get_token", lambda create=True: "T" * 40)
    state = xdr_server.XdrState()
    srv = xdr_server.start_server_thread(state)
    try:
        import urllib.request
        import urllib.error

        req = urllib.request.Request("http://127.0.0.1:18999/v1/health", headers={"Authorization": "Bearer " + "T" * 40})
        with urllib.request.urlopen(req, timeout=5) as r:
            body = json.loads(r.read())
        assert body["status"] == "ok"
        assert str(body["version"]).startswith("4.5")
        try:
            urllib.request.urlopen("http://127.0.0.1:18999/v1/health", timeout=5)
            assert False, "sin token debe dar 401"
        except urllib.error.HTTPError as e:
            assert e.code == 401
        req2 = urllib.request.Request(
            "http://127.0.0.1:18999/v1/analyze/dns",
            data=json.dumps({"domain": "example.com"}).encode(),
            headers={"Authorization": "Bearer " + "T" * 40, "Content-Type": "application/json"},
            method="POST",
        )
        with urllib.request.urlopen(req2, timeout=5) as r:
            res = json.loads(r.read())
        assert "domain_hash" in res and "domain" not in res
        assert res["dry_run"] is True
    finally:
        srv.shutdown()
        srv.server_close()
