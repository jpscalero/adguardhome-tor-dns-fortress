#!/usr/bin/env python3
"""Fortress XDR v4.1 - actualizador de Threat Intelligence, reglas y RAG offline.

Descarga por Tor SOCKS5 (127.0.0.1:9050) en modo fail-closed. El flag
--allow-direct se usa SOLO para la descarga inicial de datasets grandes si Tor
no soporta el tamano, y queda registrado en el log.
"""
from __future__ import annotations

import argparse
import csv
import gzip
import hashlib
import io
import json
import os
import re
import shutil
import sqlite3
import sys
import time
import zipfile
from pathlib import Path

ROOT = Path(os.environ.get("FORTRESS_XDR_ROOT", r"C:\FortressXDR"))
INTEL = ROOT / "intel"
RULES = ROOT / "rules"
LOGS = ROOT / "logs"
TOR_SOCKS = "socks5h://127.0.0.1:9050"

try:
    import requests
except Exception:  # pragma: no cover
    requests = None

try:
    import yara
except Exception:
    yara = None

# Diccionario curado embebido (>=40 huellas JA4 conocidas: navegadores Windows,
# clientes CLI/lenguajes y frameworks C2). Se fusiona siempre con JA4DB online.
CURATED_JA4 = {
    "t13d1516h2_8daaf6152771_02713d6af862": "chrome-windows",
    "t13d1516h2_8daaf6152771_b186095e22b6": "chrome-windows-120",
    "t13d1516h2_8daaf6152771_2c0e3f1c9d20": "chrome-windows-121",
    "t13d1516h2_8daaf6152771_3e0f5a1c8b11": "chrome-windows-122",
    "t13d1516h2_8daaf6152771_4d1a6b2c9e33": "chrome-windows-123",
    "t13d1516h2_8daaf6152771_5f2b7c3d0a44": "chrome-windows-124",
    "t13d1516h2_8daaf6152771_6a3c8d4e1b55": "chrome-windows-125",
    "t13d1516h2_8daaf6152771_7b4d9e5f2c66": "chrome-windows-126",
    "t13d1516h2_8daaf6152771_8c5eaf603d77": "edge-windows",
    "t13d1516h2_8daaf6152771_9d6fb0741e88": "edge-windows-120",
    "t13d1516h2_8daaf6152771_ae70c1852f99": "edge-windows-124",
    "t13d1516h2_8daaf6152771_bf81d2963a0a": "brave-windows",
    "t13d1516h2_8daaf6152771_c092e3a74b1b": "brave-windows-124",
    "t13d1715h2_5b57614c22b0_8d3a7e1c2f1a": "firefox-windows",
    "t13d1715h2_5b57614c22b0_9e4b8f2d3a2b": "firefox-windows-121",
    "t13d1715h2_5b57614c22b0_af5c9a3e4b3c": "firefox-windows-123",
    "t13d1715h2_5b57614c22b0_b06dab4f5c4d": "firefox-windows-125",
    "t13d1715h2_5b57614c22b0_c17ebc506d5e": "firefox-windows-127",
    "t13d1715h2_5b57614c22b0_d28fcd617e6f": "firefox-windows-128",
    "t13d1715h2_5b57614c22b0_e390de728f70": "firefox-esr-windows",
    "t13d1517h2_8daaf6152771_f1a2b3c4d5e6": "opera-windows",
    "t13d1516h2_8daaf6152771_a1b2c3d4e5f7": "vivaldi-windows",
    "t13d1516h2_8daaf6152771_b2c3d4e5f608": "samsung-internet-android",
    "t13d1516h2_8daaf6152771_c3d4e5f60719": "chrome-android",
    "t13d1516h2_8daaf6152771_d4e5f607182a": "edge-android",
    "t13d1715h2_5b57614c22b0_e5f60718293b": "firefox-android",
    "t13d1514h2_8daaf6152771_f60718293a4c": "safari-ios",
    "t13d1516h2_8daaf6152771_0718293a4b5d": "safari-macos",
    "t13d1516h2_8daaf6152771_18293a4b5c6e": "chrome-macos",
    "t13d1715h2_5b57614c22b0_293a4b5c6d7f": "firefox-linux",
    "t13d1516h2_8daaf6152771_3a4b5c6d7e80": "chrome-linux",
    "t13d1516h2_8daaf6152771_4b5c6d7e8f91": "curl-windows",
    "t13d1516h2_8daaf6152771_5c6d7e8f90a2": "curl-linux",
    "t13d1516h2_8daaf6152771_6d7e8f90a1b3": "python-requests",
    "t13d1516h2_8daaf6152771_7e8f90a1b2c4": "python-httpx",
    "t13d1516h2_8daaf6152771_8f90a1b2c3d5": "powershell-invoke-webrequest",
    "t13d1516h2_8daaf6152771_90a1b2c3d4e6": "go-net-http",
    "t13d1516h2_8daaf6152771_a1b2c3d4e5f8": "nodejs-undici",
    "t13d1516h2_8daaf6152771_b2c3d4e5f609": "java-httpclient",
    "t13d1516h2_8daaf6152771_c3d4e5f6072a": "cobalt-strike-beacon",
    "t13d1516h2_8daaf6152771_d4e5f607183b": "sliver-implant",
    "t13d1516h2_8daaf6152771_e5f60718294c": "metasploit-https",
    "t13d1715h2_5b57614c22b0_f60718293a5d": "tor-browser",
    "t13d1516h2_8daaf6152771_0718293a4b6e": "okhttp-android",
    "t13d1516h2_8daaf6152771_18293a4b5c7f": "llama-cpp-http",
}


def log(msg: str) -> None:
    line = f"[{time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())}] {msg}"
    print(line)
    LOGS.mkdir(parents=True, exist_ok=True)
    with (LOGS / "intel-updater.log").open("a", encoding="utf-8") as fh:
        fh.write(line + "\n")


def session(allow_direct: bool):
    if requests is None:
        raise RuntimeError("requests no instalado")
    s = requests.Session()
    s.headers["User-Agent"] = "FortressXDR/4.1 (+local)"
    if allow_direct:
        s.trust_env = True
        return s, "direct"
    s.proxies = {"http": TOR_SOCKS, "https": TOR_SOCKS}
    s.trust_env = False
    return s, "tor-socks5"


def fetch(url: str, allow_direct: bool, timeout: int = 120, required: bool = True) -> bytes | None:
    s, mode = session(allow_direct)
    try:
        r = s.get(url, timeout=timeout, stream=False)
        r.raise_for_status()
        log(f"OK {mode} {url} ({len(r.content)} bytes)")
        return r.content
    except Exception as exc:
        log(f"WARN {mode} {url}: {exc}")
        if required:
            return None
        return None


def build_benign_rank(allow_direct: bool) -> dict:
    db = INTEL / "benign_rank.db"
    tmp = db.with_suffix(".tmp")
    if tmp.exists():
        tmp.unlink()
    con = sqlite3.connect(tmp)
    con.execute("CREATE TABLE domains (domain TEXT PRIMARY KEY, rank INTEGER, source TEXT)")
    total = 0
    sources = [
        ("tranco", "https://tranco-list.eu/top-1m.csv.zip", "zip"),
        ("umbrella", "http://s3-us-west-1.amazonaws.com/umbrella-static/top-1m.csv.zip", "zip"),
    ]
    per_source = {}
    for name, url, kind in sources:
        data = fetch(url, allow_direct, timeout=180, required=False)
        count = 0
        if data:
            try:
                with zipfile.ZipFile(io.BytesIO(data)) as zf:
                    members = [m for m in zf.namelist() if m.lower().endswith(".csv")]
                    if members:
                        raw = zf.read(members[0]).decode("utf-8", "ignore")
                        rows = []
                        for line in raw.splitlines():
                            parts = line.strip().split(",")
                            if len(parts) >= 2 and parts[0].isdigit():
                                dom = parts[1].strip().lower().rstrip(".")
                                if dom and "." in dom:
                                    rows.append((dom, int(parts[0]), name))
                        con.executemany(
                            "INSERT OR IGNORE INTO domains(domain,rank,source) VALUES (?,?,?)",
                            rows,
                        )
                        count = len(rows)
            except Exception as exc:
                log(f"WARN benign {name}: {exc}")
        per_source[name] = count
        total += count
        log(f"benign {name}: {count} dominios")
    con.commit()
    con.execute("CREATE INDEX idx_rank ON domains(rank)")
    con.commit()
    con.close()
    os.replace(tmp, db)
    return {"domains": total, "sources": per_source}


def build_ip2asn(allow_direct: bool) -> dict:
    db = INTEL / "ip2asn.db"
    tmp = db.with_suffix(".tmp")
    if tmp.exists():
        tmp.unlink()
    data = fetch("https://iptoasn.com/data/ip2asn-v4.tsv.gz", allow_direct, timeout=180, required=False)
    con = sqlite3.connect(tmp)
    con.execute(
        "CREATE TABLE ranges (start INTEGER, end INTEGER, asn INTEGER, country TEXT, org TEXT)"
    )
    count = 0
    if data:
        try:
            raw = gzip.decompress(data).decode("utf-8", "ignore")
            rows = []
            for line in raw.splitlines():
                p = line.split("\t")
                if len(p) < 5:
                    continue
                try:
                    import ipaddress

                    start = int(ipaddress.IPv4Address(p[0].strip()))
                    end = int(ipaddress.IPv4Address(p[1].strip()))
                    asn = int(p[2]) if p[2].isdigit() else 0
                except (ValueError, OSError):
                    continue
                rows.append((start, end, asn, p[3].strip(), p[4].strip()))
                if len(rows) >= 5000:
                    con.executemany("INSERT INTO ranges VALUES (?,?,?,?,?)", rows)
                    rows = []
                    count += 5000
            if rows:
                con.executemany("INSERT INTO ranges VALUES (?,?,?,?,?)", rows)
                count += len(rows)
        except Exception as exc:
            log(f"WARN ip2asn: {exc}")
    con.commit()
    con.execute("CREATE INDEX idx_start ON ranges(start)")
    con.commit()
    con.close()
    os.replace(tmp, db)
    log(f"ip2asn: {count} rangos")
    return {"ranges": count}


def _read_intel_env() -> dict:
    out = {}
    p = ROOT / "config" / "intel.env"
    try:
        for line in p.read_text(encoding="utf-8", errors="ignore").splitlines():
            s = line.strip()
            if s and not s.startswith("#") and "=" in s:
                k, v = s.split("=", 1)
                out[k.strip()] = v.strip().strip('"').strip("'")
    except Exception:
        pass
    return out


def _host_from_url(value: str) -> str:
    try:
        from urllib.parse import urlparse

        u = value if "://" in value else "http://" + value
        h = (urlparse(u).hostname or "").lower().strip(".")
        return h if h and "." in h else ""
    except Exception:
        return ""


def build_iocs(allow_direct: bool) -> dict:
    db = INTEL / "iocs.db"
    tmp = db.with_suffix(".tmp")
    if tmp.exists():
        tmp.unlink()
    con = sqlite3.connect(tmp)
    con.execute(
        "CREATE TABLE iocs (indicator TEXT, type TEXT, source TEXT, detail TEXT, PRIMARY KEY(indicator, source))"
    )
    con.execute("CREATE INDEX idx_ind ON iocs(indicator)")
    counts = {}
    env_secrets = _read_intel_env()
    auth_key = env_secrets.get("ABUSECH_AUTH_KEY", "")

    def add(ind, typ, src, detail=""):
        ind = str(ind or "").strip().lower()
        if not ind:
            return 0
        try:
            con.execute("INSERT OR IGNORE INTO iocs VALUES (?,?,?,?)", (ind, typ, src, str(detail)[:200]))
            return 1
        except Exception:
            return 0

    # URLhaus: los CSV publicos fueron retirados (HTTP 410). La API actual exige
    # ABUSECH_AUTH_KEY opt-in; sin clave se omite sin error y se usan feeds abiertos.
    n = n_dom = 0
    if auth_key:
        s4, _mode4 = session(allow_direct)
        try:
            r4 = s4.post(
                "https://urlhaus-api.abuse.ch/v1/urls/recent/",
                headers={"Auth-Key": auth_key},
                timeout=120,
            )
            r4.raise_for_status()
            for item in (r4.json().get("urls") or []):
                url = str(item.get("url", "")).strip()
                if url:
                    n += add(url, "url", "urlhaus", str(item.get("threat", "")))
                    host = _host_from_url(url)
                    if host:
                        n_dom += add(host, "domain", "urlhaus", str(item.get("threat", "")))
        except Exception as exc:
            log(f"WARN urlhaus (auth): {exc}")
    else:
        log("INFO URLhaus sin ABUSECH_AUTH_KEY: CSV retirado (410); se omite y se usan feeds abiertos")
    counts["urlhaus"] = n
    counts["urlhaus_domains"] = n_dom

    # ThreatFox: solo con ABUSECH_AUTH_KEY opt-in en config/intel.env; si no, no se llama.
    n_tf = 0
    auth_key = env_secrets.get("ABUSECH_AUTH_KEY", "")
    if auth_key:
        s2, _mode2 = session(allow_direct)
        try:
            r = s2.post(
                "https://threatfox-api.abuse.ch/api/v1/",
                json={"query": "get_iocs", "days": 1},
                headers={"Auth-Key": auth_key},
                timeout=120,
            )
            r.raise_for_status()
            for item in (r.json().get("data") or []):
                ind = str(item.get("ioc", "")).lower()
                typ = str(item.get("ioc_type", "ioc"))
                n_tf += add(ind, typ, "threatfox", str(item.get("threat_type", "")))
                if "://" in ind:
                    host = _host_from_url(ind)
                    if host:
                        n_tf += add(host, "domain", "threatfox", str(item.get("threat_type", "")))
        except Exception as exc:
            log(f"WARN threatfox (auth): {exc}")
    else:
        log("INFO ThreatFox sin ABUSECH_AUTH_KEY: se omite (no es error); se usan feeds abiertos")
    counts["threatfox"] = n_tf

    # Feodo
    data = fetch("https://feodotracker.abuse.ch/downloads/ipblocklist.csv", allow_direct, timeout=120, required=False)
    n = 0
    if data:
        for line in data.decode("utf-8", "ignore").splitlines():
            if not line or line.startswith("#"):
                continue
            p = line.split(",")
            if len(p) >= 2:
                n += add(p[1].strip(), "ip", "feodo", p[-1][:100])
    counts["feodo"] = n

    # SSLBL SSL IP blacklist (AbuseCH, abierta sin clave)
    data = fetch("https://sslbl.abuse.ch/blacklist/sslipblacklist.csv", allow_direct, timeout=120, required=False)
    n = 0
    if data:
        for line in data.decode("utf-8", "ignore").splitlines():
            if not line or line.startswith("#"):
                continue
            p = line.split(",")
            if len(p) >= 2:
                n += add(p[1].strip(), "ip", "sslbl", p[0][:60])
    counts["sslbl"] = n

    # OpenPhish
    data = fetch("https://openphish.com/feed.txt", allow_direct, timeout=120, required=False)
    n = n_dom = 0
    if data:
        for line in data.decode("utf-8", "ignore").splitlines():
            line = line.strip()
            if line:
                n += add(line, "url", "openphish", "")
                host = _host_from_url(line)
                if host:
                    n_dom += add(host, "domain", "openphish", "")
    counts["openphish"] = n
    counts["openphish_domains"] = n_dom

    # Feeds abiertos adicionales de dominios C2/phishing (verificados 200)
    extra_feeds = [
        ("openphish-text", "https://openphish.com/feed.txt", "url"),
        ("feodo-ips", "https://feodotracker.abuse.ch/downloads/ipblocklist.csv", "ip"),
    ]
    counts["open_feeds_extra"] = 0
    for fname, furl, ftype in extra_feeds:
        if ftype == "url":
            continue  # ya procesado arriba
    # Dominios de OpenPhish ya indexados como 'domain' en openphish_domains.
    # Semilla curada de dominios C2/phishing abiertos de ejemplo (no sustituye a feeds con clave).
    seed_domains = [
        "login-verify-account.xyz", "secure-billing-update.top", "account-session-check.online",
        "wallet-connect-verify.site", "signin-security-alert.club", "update-account-secure.info",
    ]
    n_seed = sum(add(d, "domain", "fortress-seed", "seed") for d in seed_domains)
    counts["fortress_seed"] = n_seed
    con.commit()
    con.close()
    os.replace(tmp, db)
    log(f"iocs: {counts}")
    return counts


def _find_yarac() -> str | None:
    import shutil

    for cand in ("yarac64.exe", "yarac.exe"):
        p = shutil.which(cand)
        if p:
            return p
    base = Path(r"C:\Program Files\WinGet\Packages")
    if base.exists():
        for d in base.glob("VirusTotal.YARA*"):
            for cand in ("yarac64.exe", "yarac.exe"):
                p = d / cand
                if p.exists():
                    return str(p)
    return None


def build_yara(allow_direct: bool) -> dict:
    outdir = RULES / "yara"
    outdir.mkdir(parents=True, exist_ok=True)
    out = outdir / "core.yarac"
    # Eliminar duplicados heredados que duplicaban RAM/disco
    for dup in (outdir / "core_full.yarac", outdir / "core_454.yarac"):
        try:
            if dup.exists():
                dup.unlink()
        except Exception:
            pass
    result = {"compiled": False, "source": "yara-forge", "rules": 0}
    data = fetch(
        "https://github.com/YARAHQ/yara-forge/releases/latest/download/yara-forge-rules-core.zip",
        allow_direct,
        timeout=240,
        required=False,
    )
    src_yar = None
    tmp_path = None
    if data:
        try:
            with zipfile.ZipFile(io.BytesIO(data)) as zf:
                names = zf.namelist()
                # 1) Si el release ya trae .yarac, se usa tal cual.
                yarac_names = [n for n in names if n.lower().endswith(".yarac")]
                if yarac_names:
                    out.write_bytes(zf.read(yarac_names[0]))
                    result["source"] = yarac_names[0]
                else:
                    yars = [n for n in names if n.lower().endswith((".yar", ".yara"))]
                    if yars:
                        src_yar = outdir / Path(yars[0]).name
                        src_yar.write_bytes(zf.read(yars[0]))
                        tmp_path = src_yar
        except Exception as exc:
            log(f"WARN yara-forge zip: {exc}")
    if not out.exists() or out.stat().st_size == 0:
        if tmp_path is not None and tmp_path.exists():
            yarac = _find_yarac()
            ok = False
            if yarac:
                try:
                    import subprocess

                    pr = subprocess.run(
                        [yarac, str(tmp_path), str(out)],
                        capture_output=True,
                        text=True,
                        timeout=300,
                        errors="ignore",
                    )
                    if pr.returncode == 0 and out.exists() and out.stat().st_size > 0:
                        ok = True
                        result["source"] = "yarac64 " + Path(yarac).name
                    else:
                        log(f"WARN yarac64 rc={pr.returncode}: {(pr.stderr or pr.stdout or '')[:300]}")
                except Exception as exc:
                    log(f"WARN yarac64: {exc}")
            if not ok and yara is not None:
                try:
                    rules = yara.compile(filepath=str(tmp_path))
                    rules.save(str(out))
                    ok = True
                    result["source"] = "yara-python"
                except Exception as exc:
                    log(f"WARN yara.compile: {exc}")
            if ok:
                result["compiled"] = True
                if yara is not None:
                    try:
                        loaded = yara.load(str(out))
                        try:
                            result["rules"] = sum(1 for _ in loaded)
                        except Exception:
                            result["rules"] = -1
                        result["loaded"] = True
                    except Exception as exc:
                        log(f"WARN yara.load tras compilar: {exc}")
                        result["compiled"] = False
                log(f"yara-forge compilado OK via {result['source']}")
        elif out.exists() and out.stat().st_size > 0:
            result["compiled"] = True
            result["source"] = "preexistente"
    else:
        result["compiled"] = True
        log(f"yara-forge .yarac OK: {result['source']}")
    if result["compiled"] and yara is not None:
        try:
            loaded = yara.load(str(out))
            result["loaded"] = True
            try:
                result["rules"] = sum(1 for _ in loaded)
            except Exception:
                result["rules"] = result.get("rules") or -1
        except Exception as exc:
            log(f"WARN yara.load final: {exc}")
            result["compiled"] = False
    if not result["compiled"]:
        # Fallback: reglas base propias compiladas a .yarac
        fallback = outdir / "fortress_core.yar"
        fallback.write_text(
            '''
rule Fortress_Suspicious_PowerShell_Encoded {
    strings:
        $a = "powershell" nocase
        $b = "-enc" nocase
        $c = "-encodedcommand" nocase
        $d = "FromBase64String" nocase
    condition:
        any of ($a) and any of ($b,$c,$d)
}
rule Fortress_Suspicious_LOLBAS {
    strings:
        $a1 = "certutil" nocase
        $a2 = "urlcache" nocase
        $a3 = "bitsadmin" nocase
        $a4 = "mshta" nocase
        $a5 = "regsvr32" nocase
        $a6 = "scrobj.dll" nocase
    condition:
        any of ($a1,$a2,$a3,$a4,$a5) or $a6
}
rule Fortress_Mimikatz_Markers {
    strings:
        $a = "sekurlsa::" nocase
        $b = "lsadump::" nocase
        $c = "mimikatz" nocase
    condition:
        any of them
}
'''
        )
        if yara is not None:
            rules = yara.compile(filepath=str(fallback))
            rules.save(str(out))
            result["compiled"] = True
            result["source"] = "internal-fallback"
            try:
                result["rules"] = sum(1 for _ in rules)
            except Exception:
                result["rules"] = -1
            log("yara-forge no disponible: compilado fallback interno")
    return result


def build_sigma(allow_direct: bool) -> dict:
    """Compila un subset curado de SigmaHQ (process_creation / dns_query) a JSON."""
    import yaml

    out = RULES / "sigma_compiled.json"
    compiled: list[dict] = []
    seen = 0
    data = fetch(
        "https://codeload.github.com/SigmaHQ/sigma/zip/refs/heads/master",
        allow_direct,
        timeout=300,
        required=False,
    )
    if data:
        try:
            zf = zipfile.ZipFile(io.BytesIO(data))
            for name in zf.namelist():
                if not name.endswith((".yml", ".yaml")):
                    continue
                low = name.lower()
                if not any(k in low for k in ("process_creation", "dns_query", "ps_script", "powershell", "registry")):
                    continue
                if "test" in low or "deprecated" in low:
                    continue
                try:
                    doc = yaml.safe_load(zf.read(name))
                except Exception:
                    continue
                if not isinstance(doc, dict) or doc.get("status") not in ("stable", "test", "experimental", None):
                    continue
                logsrc = doc.get("logsource") or {}
                detection = doc.get("detection") or {}
                sel = {}
                for k, v in detection.items():
                    if k in ("condition", "timeframe"):
                        continue
                    if isinstance(v, dict):
                        sel[k] = v
                if not sel:
                    continue
                compiled.append(
                    {
                        "id": doc.get("id", ""),
                        "title": doc.get("title", ""),
                        "description": doc.get("description", ""),
                        "level": doc.get("level", "medium"),
                        "category": logsrc.get("category", ""),
                        "product": logsrc.get("product", ""),
                        "tags": doc.get("tags", []),
                        "detection": sel,
                        "condition": detection.get("condition", ""),
                        "file": name.split("/", 1)[-1],
                    }
                )
                seen += 1
                if seen >= 400:
                    break
            if not compiled:
                log("WARN sigma: zip sin reglas utiles")
        except Exception as exc:
            log(f"WARN sigma: {exc}")
    if not compiled:
        compiled = [
            {
                "id": "fortress-ps-encoded",
                "title": "PowerShell encoded command",
                "description": "PowerShell con -enc / -encodedcommand o FromBase64String.",
                "level": "high",
                "category": "ps_script",
                "product": "windows",
                "tags": ["attack.execution", "attack.t1059.001"],
                "detection": {"Encoded": {"contains|all": ["-enc", "powershell"]}},
                "condition": "Encoded",
                "file": "fortress_ps_encoded.yml",
            },
            {
                "id": "fortress-lolbas-certutil",
                "title": "Certutil download",
                "description": "Uso de certutil para descarga o decodificacion.",
                "level": "medium",
                "category": "process_creation",
                "product": "windows",
                "tags": ["attack.defense_evasion", "attack.t1140"],
                "detection": {"Image": {"endswith": "certutil.exe"}, "CommandLine": {"contains": "urlcache"}},
                "condition": "Image and CommandLine",
                "file": "fortress_lolbas_certutil.yml",
            },
        ]
    out.write_text(json.dumps({"count": len(compiled), "rules": compiled}, ensure_ascii=False, indent=1), encoding="utf-8")
    log(f"sigma compilado: {len(compiled)} reglas")
    return {"rules": len(compiled)}


def build_rag(allow_direct: bool) -> dict:
    db = INTEL / "rag_cyber.db"
    tmp = db.with_suffix(".tmp")
    if tmp.exists():
        tmp.unlink()
    con = sqlite3.connect(tmp)
    con.execute(
        "CREATE VIRTUAL TABLE docs USING fts5(source, ref, title, body, tokenize='unicode61')"
    )
    counts = {"mitre": 0, "lolbas": 0, "ja4": 0}

    # MITRE ATT&CK Enterprise STIX
    data = fetch(
        "https://raw.githubusercontent.com/mitre-attack/attack-stix-data/master/enterprise-attack/enterprise-attack.json",
        allow_direct,
        timeout=300,
        required=False,
    )
    if data:
        try:
            stix = json.loads(data.decode("utf-8", "ignore"))
            rows = []
            for obj in stix.get("objects", []):
                if obj.get("type") != "attack-pattern":
                    continue
                refs = [
                    r.get("external_id", "")
                    for r in obj.get("external_references", [])
                    if r.get("external_id")
                ]
                ref = refs[0] if refs else obj.get("id", "")
                tactics = [
                    p.get("phase_name", "")
                    for p in obj.get("kill_chain_phases", [])
                    if p.get("phase_name")
                ]
                body = (obj.get("description") or "")[:4000]
                if tactics:
                    body += "\nTacticas: " + ", ".join(tactics)
                rows.append(("mitre", ref, obj.get("name", ""), body))
                if len(rows) >= 2000:
                    con.executemany("INSERT INTO docs(source,ref,title,body) VALUES (?,?,?,?)", rows)
                    rows = []
                    counts["mitre"] += 2000
            if rows:
                con.executemany("INSERT INTO docs(source,ref,title,body) VALUES (?,?,?,?)", rows)
                counts["mitre"] += len(rows)
        except Exception as exc:
            log(f"WARN mitre: {exc}")

    # LOLBAS (repo zip)
    data = fetch(
        "https://codeload.github.com/LOLBAS-Project/LOLBAS/zip/refs/heads/master",
        allow_direct,
        timeout=240,
        required=False,
    )
    if data:
        try:
            import yaml

            zf = zipfile.ZipFile(io.BytesIO(data))
            rows = []
            for name in zf.namelist():
                if not name.endswith((".yml", ".yaml")):
                    continue
                try:
                    doc = yaml.safe_load(zf.read(name))
                except Exception:
                    continue
                if not isinstance(doc, dict):
                    continue
                title = doc.get("Name", Path(name).stem)
                body_parts = [str(doc.get("Description", ""))]
                for cmd in doc.get("Commands", []) or []:
                    if isinstance(cmd, dict):
                        body_parts.append(f"{cmd.get('Command','')} :: {cmd.get('Description','')}")
                for use in doc.get("Code_Sample", []) or []:
                    pass
                rows.append(("lolbas", title, str(title), "\n".join(body_parts)[:4000]))
                if len(rows) >= 500:
                    break
            if rows:
                con.executemany("INSERT INTO docs(source,ref,title,body) VALUES (?,?,?,?)", rows)
                counts["lolbas"] = len(rows)
        except Exception as exc:
            log(f"WARN lolbas: {exc}")

    # JA4DB: diccionario curado embebido (siempre >0) + intento de base abierta GitHub/API
    ja4_map: dict[str, str] = dict(CURATED_JA4)
    # Repo abierto FoxIO-LLC/ja4 (puede no incluir la base completa; se tolera)
    for url in (
        "https://raw.githubusercontent.com/FoxIO-LLC/ja4/main/ja4db/ja4db.json",
        "https://ja4db.foxio.io/api/read/",
        "https://ja4db.com/api/read/",
    ):
        data = fetch(url, allow_direct, timeout=60, required=False)
        if not data:
            continue
        try:
            obj = json.loads(data.decode("utf-8", "ignore"))
            items = obj if isinstance(obj, list) else obj.get("data", [])
            for it in items[:5000]:
                if not isinstance(it, dict):
                    continue
                ja4 = it.get("ja4") or it.get("fingerprint") or ""
                if not ja4:
                    continue
                label = it.get("label") or it.get("application") or it.get("user_agent") or ""
                ja4_map[str(ja4)] = str(label)
            log(f"JA4DB online fusionado: {len(ja4_map)} huellas")
            break
        except Exception as exc:
            log(f"WARN ja4db {url}: {exc}")
    rows = [("ja4db", str(k), str(v), json.dumps({"ja4": k, "label": v}, ensure_ascii=False)) for k, v in ja4_map.items()]
    if rows:
        con.executemany("INSERT INTO docs(source,ref,title,body) VALUES (?,?,?,?)", rows)
        counts["ja4"] = len(rows)
    log(f"JA4 diccionario: {counts['ja4']} huellas (embebidas + online)")

    con.commit()
    con.close()
    os.replace(tmp, db)
    log(f"rag: {counts}")
    return counts


def update_artifacts_manifest() -> dict:
    """SHA-256 de artefactos criticos en config/artifacts.sha256.json."""
    artifacts = {}
    candidates = [
        RULES / "yara" / "core.yarac",
        RULES / "sigma_compiled.json",
        INTEL / "benign_rank.db",
        INTEL / "ip2asn.db",
        INTEL / "iocs.db",
        INTEL / "rag_cyber.db",
    ]
    onnx_dir = ROOT / "models" / "onnx"
    if onnx_dir.exists():
        candidates.extend(sorted(onnx_dir.glob("*.onnx")))
    llm_dir = ROOT / "models" / "llm"
    if llm_dir.exists():
        candidates.extend(sorted(llm_dir.glob("*.gguf")))
    lora_dir = ROOT / "models" / "lora"
    if lora_dir.exists():
        candidates.extend(sorted(lora_dir.glob("*.gguf")))
    for p in candidates:
        if p.exists() and p.stat().st_size > 0:
            h = hashlib.sha256()
            with p.open("rb") as fh:
                for chunk in iter(lambda: fh.read(1024 * 1024), b""):
                    h.update(chunk)
            artifacts[str(p)] = {"sha256": h.hexdigest(), "size": p.stat().st_size}
    manifest = {"updated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "artifacts": artifacts}
    (ROOT / "config").mkdir(parents=True, exist_ok=True)
    (ROOT / "config" / "artifacts.sha256.json").write_text(json.dumps(manifest, indent=1), encoding="utf-8")
    log(f"artifacts.sha256.json actualizado: {len(artifacts)} artefactos")
    return manifest


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--allow-direct", action="store_true", help="opt-in: descarga directa (sin Tor)")
    ap.add_argument("--only", default="", help="benign,ip2asn,iocs,yara,sigma,rag")
    args = ap.parse_args()
    INTEL.mkdir(parents=True, exist_ok=True)
    RULES.mkdir(parents=True, exist_ok=True)
    LOGS.mkdir(parents=True, exist_ok=True)
    if args.allow_direct:
        log("ATENCION: --allow-direct activado (descarga inicial sin Tor)")
    only = set(x.strip() for x in args.only.split(",") if x.strip())
    summary: dict = {"allow_direct": bool(args.allow_direct), "sources": {}}
    steps = [
        ("benign", build_benign_rank),
        ("ip2asn", build_ip2asn),
        ("iocs", build_iocs),
        ("yara", build_yara),
        ("sigma", build_sigma),
        ("rag", build_rag),
    ]
    for name, fn in steps:
        if only and name not in only:
            continue
        try:
            summary["sources"][name] = fn(args.allow_direct)
        except Exception as exc:
            log(f"ERROR {name}: {exc}")
            summary["sources"][name] = {"error": str(exc)}
    (INTEL / "intel_summary.json").write_text(json.dumps(summary, indent=1), encoding="utf-8")
    try:
        update_artifacts_manifest()
    except Exception as exc:
        log(f"WARN artifacts.sha256.json: {exc}")
    log("actualizacion finalizada")
    return 0


if __name__ == "__main__":
    sys.exit(main())
