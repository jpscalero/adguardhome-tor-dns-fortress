"""Tests v4.5: integridad SHA-256, DNS bypass, memscan RWX, sandbox .wsb, phishing y scoring."""
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "src"))

from xdr_integrity import IntegrityVerifier  # noqa: E402
from xdr_dns_bypass import DnsBypassDetector  # noqa: E402
from xdr_memscan import RwxRegion, scan_pid_summary, self_test  # noqa: E402
from xdr_sandbox import generate_wsb  # noqa: E402
from xdr_engines import (  # noqa: E402
    phishing_score,
    dictionary_dga_score,
    fast_flux_score,
    beacon_jitter_score,
    tunnel_features,
    TUNNEL_FEATURES,
    XdrEngines,
)


def test_integrity_manifest_valid_and_detects_tamper(tmp_path):
    iv = IntegrityVerifier()
    if iv.manifest_path.exists():
        res = iv.verify_all()
        assert res["count"] >= 5
        assert res["ok"] is True, res["failed"]
    # fichero manipulado con manifiesto propio -> rechazo fail-safe
    sample = tmp_path / "fake.onnx"
    sample.write_bytes(b"modelo-bueno")
    good = hashlib.sha256(b"modelo-bueno").hexdigest()
    man = tmp_path / "manifest.json"
    man.write_text(json.dumps({"artifacts": {str(sample): {"sha256": good}}}), encoding="utf-8")
    iv2 = IntegrityVerifier(man)
    assert iv2.verify(sample)[0] is True
    sample.write_bytes(b"modelo-manipulado")
    ok, detail = iv2.verify(sample)
    assert ok is False and detail == "sha256_mismatch"


def test_dns_bypass_detects_and_excludes():
    det = DnsBypassDetector()
    det.note_dns("203.0.113.5", 4321)
    f1 = det.check_connection(4321, "203.0.113.77", "203.0.113.77")
    assert any(x["kind"] == "DNS_BYPASS_DETECTED" for x in f1)
    f2 = det.check_connection(4321, "198.51.100.99", "198.51.100.99")
    assert any(x["kind"] == "DNS_BYPASS_DETECTED" for x in f2)
    det.note_dns("203.0.113.88", 5555)
    f3 = det.check_connection(5555, "203.0.113.88", "203.0.113.88")
    assert not any(x["kind"] == "DNS_BYPASS_DETECTED" for x in f3)
    f4 = det.check_connection(5555, "192.168.1.10", "192.168.1.10")
    assert f4 == []
    # tor.exe hacia nodo guarda no alerta
    f5 = det.check_connection(999, "198.51.100.50", "198.51.100.50", process_name="tor.exe")
    assert f5 == []
    # cache DNS del host (Windows Dnscache): otra PID conectando a IP recien resuelta no dispara FP
    f6 = det.check_connection(7777, "203.0.113.88", "203.0.113.88", process_name="gh.exe")
    assert f6 == []
    # deduplicacion 60s: segunda conexion inmediata a IP no resuelta no duplica alerta
    f7 = det.check_connection(4321, "203.0.113.77", "203.0.113.77")
    assert f7 == []
    assert det.alerts == 2


def test_persistence_registry_filter_and_llm_lock():
    from xdr_daemon import is_persistence_registry_key
    from xdr_llm_orchestrator import LlmOrchestrator

    assert is_persistence_registry_key(r"HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run\Evil") is True
    assert is_persistence_registry_key(r"HKLM\SYSTEM\CurrentControlSet\Services\EvilSvc\ImagePath") is True
    assert is_persistence_registry_key(r"HKLM\SYSTEM\CurrentControlSet\Services\EvilSvc\Parameters\ServiceDll") is True
    assert is_persistence_registry_key(r"HKLM\SYSTEM\CurrentControlSet\Services\bam\State\UserSettings\S-1-5-21-1\foo") is False
    assert is_persistence_registry_key(r"HKLM\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\abc") is False
    orch = LlmOrchestrator(cleanup_orphans=False)
    try:
        assert hasattr(orch, "_start_lock")
        assert hasattr(orch, "_cleanup_orphan_llama")
        assert orch.is_running() is False
    finally:
        orch.shutdown()


def test_memscan_readonly_self_scan():
    res = self_test()
    assert res["available"] is True
    assert isinstance(res["rwx_regions"], int)
    assert "yara_hits" in res


def test_sandbox_wsb_template(tmp_path, monkeypatch):
    import xdr_sandbox

    monkeypatch.setattr(xdr_sandbox, "SANDBOX_DIR", tmp_path / "sandbox")
    sample = tmp_path / "evil.exe"
    sample.write_bytes(b"MZ")
    out = xdr_sandbox.generate_wsb(str(sample), name="testwsb", readonly=True)
    try:
        txt = out.read_text(encoding="utf-8")
        assert "<Networking>Disable</Networking>" in txt
        assert "<ReadOnly>true</ReadOnly>" in txt
        assert "C:\\Samples" in txt
    finally:
        out.unlink(missing_ok=True)


def test_v45_signals_and_features():
    assert phishing_score("paypal-secure-login-verify.xyz") >= 50
    assert phishing_score("login.microsoftonline.com") == 0.0
    assert phishing_score("www.google.com") == 0.0
    assert fast_flux_score({"ips": ["1.1.1.1", "8.8.8.8", "9.9.9.9"], "ttl": 30, "asns": ["1", "2", "3"]}) >= 70
    assert beacon_jitter_score({"cv": 0.12, "count": 8}) >= 70
    feats = tunnel_features("cdn-abcdef0123456789abcdef0123456789abcdef012345.cloudfront.example.net", {"qtype": "TXT", "nxdomain_ratio": 0.8})
    assert len(feats) == 18 == len(TUNNEL_FEATURES)
    # dominio de diccionario no rankeado -> 0.95; dominio oficial -> 0.0
    assert dictionary_dga_score("goldentower9240.xyz", None) >= 0.9
    assert dictionary_dga_score("blackberry.com", 1000) == 0.0


def test_sigma_or_and_filter_and_ioc_exact():
    eng = XdrEngines()
    assert eng.yara_rules is None  # YARA lazy: no se carga al iniciar
    # regla OR: debe casar con uno de los dos comandos
    eng.sigma = {"rules": [{"title": "or-test", "detection": {"selection": {"CommandLine": ["certutil", "bitsadmin"]}, "condition": "selection"}}]}
    assert "or-test" in eng.sigma_match({"CommandLine": "certutil -urlcache http://x"})
    assert "or-test" not in eng.sigma_match({"CommandLine": "notepad.exe"})
    # AND solo con |all
    eng.sigma = {"rules": [{"title": "all-test", "detection": {"selection": {"CommandLine|all": ["powershell", "-enc"]}, "condition": "selection"}}]}
    assert "all-test" in eng.sigma_match({"CommandLine": "powershell -enc ABC"})
    assert "all-test" not in eng.sigma_match({"CommandLine": "powershell -file x.ps1"})
    # filter + not filter
    eng.sigma = {"rules": [{"title": "filter-test", "detection": {"selection": {"Image": ["powershell.exe", "pwsh.exe"]}, "filter": {"CommandLine": "legit-script"}, "condition": "selection and not filter"}}]}
    assert "filter-test" in eng.sigma_match({"Image": "C:\\Windows\\System32\\powershell.exe", "CommandLine": "evil"})
    assert "filter-test" not in eng.sigma_match({"Image": "powershell.exe", "CommandLine": "legit-script.ps1"})
    # ioc exacto: hostname de URLhaus/OpenPhish indexado como domain
    rows = eng.ioc_lookup("doubleclick.net")
    assert isinstance(rows, list)
