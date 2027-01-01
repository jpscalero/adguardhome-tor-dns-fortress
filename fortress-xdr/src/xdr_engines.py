"""Fortress XDR v4.1 - motores locales: 4 ONNX, YARA, Sigma, TI y RAG."""
from __future__ import annotations

import json
import math
import re
import sqlite3
import threading
import time
from pathlib import Path

from xdr_config import INTEL, ONNX, RULES, load_json

try:
    import numpy as np
except Exception:  # pragma: no cover
    np = None

try:
    import onnxruntime as ort
except Exception:  # pragma: no cover
    ort = None

try:
    import yara
except Exception:  # pragma: no cover
    yara = None


class OnnxModel:
    def __init__(self, name: str, path: Path, meta_path: Path | None = None):
        self.name = name
        self.path = Path(path)
        self.meta = load_json(Path(meta_path), {}) if meta_path else {}
        self.session = None
        self.input_names: list[str] = []
        self.load_ms = 0.0
        self.error = None
        if self.path.exists() and ort is not None:
            try:
                # Verificacion SHA-256 obligatoria antes de cargar (fail-safe)
                from xdr_integrity import IntegrityVerifier

                ok, detail = IntegrityVerifier().verify(self.path)
                if not ok:
                    raise RuntimeError(f"integridad SHA-256 rechazada: {detail}")
                t0 = time.perf_counter()
                self.session = ort.InferenceSession(
                    str(self.path), providers=["CPUExecutionProvider"]
                )
                self.input_names = [i.name for i in self.session.get_inputs()]
                self.load_ms = (time.perf_counter() - t0) * 1000.0
            except Exception as exc:
                self.error = str(exc)

    @property
    def available(self) -> bool:
        return self.session is not None

    def predict(self, feeds: dict) -> dict:
        if self.session is None:
            return {"available": False}
        t0 = time.perf_counter()
        out = self.session.run(None, feeds)
        dt = (time.perf_counter() - t0) * 1000.0
        return {"available": True, "raw": out, "latency_ms": round(dt, 3)}


# ----------------------------- Feature helpers -----------------------------

_DGA_CHARS = "abcdefghijklmnopqrstuvwxyz0123456789-."
CHAR2IDX = {c: i + 2 for i, c in enumerate(_DGA_CHARS)}  # 0 pad, 1 unknown

MAX_DOMAIN_LEN = 64


def encode_domain(domain: str) -> list[int]:
    s = domain.lower().strip(".")[:MAX_DOMAIN_LEN]
    arr = [CHAR2IDX.get(c, 1) for c in s]
    arr += [0] * (MAX_DOMAIN_LEN - len(arr))
    return arr


def domain_lexical_features(domain: str) -> list[float]:
    d = domain.lower().strip(".")
    label = d.split(".")[0] if d else ""
    n = max(len(label), 1)
    digits = sum(c.isdigit() for c in label)
    hyphens = label.count("-")
    vowels = sum(c in "aeiou" for c in label)
    entropy = 0.0
    if label:
        freq = {}
        for c in label:
            freq[c] = freq.get(c, 0) + 1
        for v in freq.values():
            p = v / n
            entropy -= p * math.log2(p)
    bigrams = [label[i : i + 2] for i in range(max(len(label) - 1, 0))]
    return [
        min(n, 64) / 64.0,
        digits / n,
        hyphens / n,
        vowels / n,
        entropy / 4.5,
        len(set(bigrams)) / max(len(bigrams), 1),
        len(set(label)) / n,
    ]


TUNNEL_FEATURES = [
    "sub_len",
    "sub_entropy",
    "sub_digits_ratio",
    "sub_b64_ratio",
    "sub_hex_ratio",
    "max_label_len",
    "label_depth",
    "apex_len",
    "apex_entropy",
    "sub_unique_ratio",
    "sub_hyphen_ratio",
    "tld_len",
    "qtype_txt",
    "qtype_null",
    "qtype_cname_mx",
    "nxdomain_ratio",
    "unique_subs_per_apex",
    "iat_cv",
]


def _entropy_str(s: str) -> float:
    if not s:
        return 0.0
    freq = {}
    for c in s:
        freq[c] = freq.get(c, 0) + 1
    e = 0.0
    for v in freq.values():
        p = v / len(s)
        e -= p * math.log2(p)
    return e


def tunnel_features(domain: str, meta: dict | None = None) -> list[float]:
    meta = meta or {}
    d = domain.lower().strip(".")
    labels = d.split(".") if d else []
    if len(labels) >= 2:
        sub_labels = labels[:-2]
        apex_label = labels[-2]
        tld = labels[-1]
    else:
        sub_labels = labels[:-1]
        apex_label = labels[0] if labels else ""
        tld = labels[-1] if labels else ""
    sub = ".".join(sub_labels) if sub_labels else apex_label
    sub_flat = "".join(sub_labels) if sub_labels else apex_label
    n = max(len(sub_flat), 1)
    digits = sum(c.isdigit() for c in sub_flat)
    b64 = sum(c.isalnum() or c in "_-=" for c in sub_flat)
    hexc = sum(c in "0123456789abcdef" for c in sub_flat.lower())
    sub_ent = _entropy_str(sub_flat)
    apex_ent = _entropy_str(apex_label)
    max_label = max((len(x) for x in sub_labels), default=len(apex_label))
    qtype = str(meta.get("qtype") or "").upper()
    try:
        nx = float(meta.get("nxdomain_ratio", 0.0) or 0.0)
    except Exception:
        nx = 0.0
    try:
        usub = float(meta.get("unique_subdomains_per_apex", meta.get("unique_subdomains", 0)) or 0.0)
    except Exception:
        usub = 0.0
    try:
        iat_cv = float(meta.get("iat_cv", 0.0) or 0.0)
    except Exception:
        iat_cv = 0.0
    return [
        min(len(sub), 120) / 120.0,
        sub_ent / 5.0,
        digits / n,
        b64 / n,
        hexc / n,
        min(max_label, 64) / 64.0,
        min(len(labels), 8) / 8.0,
        min(len(apex_label), 32) / 32.0,
        apex_ent / 4.5,
        len(set(sub_flat)) / n,
        sub_flat.count("-") / n,
        len(tld) / 8.0,
        1.0 if qtype == "TXT" else 0.0,
        1.0 if qtype == "NULL" else 0.0,
        1.0 if qtype in ("CNAME", "MX") else 0.0,
        min(max(nx, 0.0), 1.0),
        min(usub, 200.0) / 200.0,
        min(max(iat_cv, 0.0), 3.0) / 3.0,
    ]


PE_FEATURES = [
    "size",
    "num_sections",
    "max_section_entropy",
    "mean_section_entropy",
    "executable_sections",
    "writable_sections",
    "has_imports",
    "suspicious_imports",
    "has_signature",
    "dll_chars",
    "entrypoint_ratio",
    "timestamp_age",
]


def pe_features(path: str) -> list[float]:
    import pefile

    try:
        pe = pefile.PE(path, fast_load=True)
        pe.parse_data_directories(
            directories=[pefile.DIRECTORY_ENTRY["IMAGE_DIRECTORY_ENTRY_IMPORT"]]
        )
    except Exception:
        return [0.0] * len(PE_FEATURES)
    secs = pe.sections or []
    ents = []
    for s in secs:
        try:
            ents.append(float(s.get_entropy()))
        except Exception:
            ents.append(0.0)
    executable = sum(1 for s in secs if s.Characteristics & 0x20000000)
    writable = sum(1 for s in secs if s.Characteristics & 0x80000000)
    imports = 0
    suspicious = 0
    susp_names = {
        "CreateRemoteThread",
        "VirtualAllocEx",
        "WriteProcessMemory",
        "OpenProcess",
        "SetWindowsHookEx",
        "CredReadA",
        "CryptUnprotectData",
        "InternetOpenUrlA",
        "URLDownloadToFileA",
        "WinExec",
        "ShellExecuteA",
        "LoadLibraryA",
        "GetProcAddress",
    }
    try:
        for entry in pe.DIRECTORY_ENTRY_IMPORT:
            for imp in entry.imports:
                imports += 1
                nm = (imp.name or b"").decode("ascii", "ignore")
                if nm in susp_names:
                    suspicious += 1
    except Exception:
        pass
    signed = 0.0
    try:
        data_dirs = getattr(pe.OPTIONAL_HEADER, "DATA_DIRECTORY", None)
        if data_dirs and len(data_dirs) > 4:
            signed = 1.0 if data_dirs[4].Size > 0 else 0.0
    except Exception:
        pass
    try:
        size = float(Path(path).stat().st_size)
    except Exception:
        size = 0.0
    ep = 0.0
    try:
        ep = float(pe.OPTIONAL_HEADER.AddressOfEntryPoint) / max(float(pe.OPTIONAL_HEADER.SizeOfImage), 1.0)
    except Exception:
        pass
    # DllCharacteristics reales: ASLR (0x40), DEP (0x100), HighEntropyVA (0x20), CFG (0x4000), GuardCF (0x4000/0x8000)
    dll_ratio = 0.0
    try:
        dc = int(pe.OPTIONAL_HEADER.DllCharacteristics)
        bits = [0x40, 0x100, 0x20, 0x4000]
        dll_ratio = sum(1 for b in bits if dc & b) / float(len(bits))
    except Exception:
        pass
    # Antiguedad real de compilacion (TimeDateStamp)
    ts_age = 0.5
    try:
        import time as _time

        ts = int(pe.FILE_HEADER.TimeDateStamp)
        if ts > 0:
            days = max(0.0, (_time.time() - ts) / 86400.0)
            ts_age = min(days / 3650.0, 1.0)
        else:
            ts_age = 1.0
    except Exception:
        pass
    return [
        min(math.log1p(size) / 25.0, 1.0),
        min(len(secs), 16) / 16.0,
        (max(ents) / 8.0) if ents else 0.0,
        (sum(ents) / len(ents) / 8.0) if ents else 0.0,
        min(executable, 8) / 8.0,
        min(writable, 8) / 8.0,
        1.0 if imports > 0 else 0.0,
        min(suspicious, 10) / 10.0,
        signed,
        dll_ratio,
        min(max(ep, 0.0), 1.0),
        ts_age,
    ]


PHISH_BRANDS = [
    "google", "microsoft", "apple", "amazon", "paypal", "netflix", "facebook", "instagram",
    "whatsapp", "telegram", "github", "gitlab", "dropbox", "adobe", "oracle", "cisco",
    "santander", "bbva", "caixabank", "sabadell", "bankinter", "unicaja", "ing", "correos",
    "dhl", "fedex", "ups", "amazonaws", "azure", "office365", "outlook", "icloud",
    "steam", "discord", "spotify", "tiktok", "twitter", "linkedin", "yahoo", "binance",
    "coinbase", "bitcoin", "metamask", "airbnb", "booking", "uber", "glovo", "mercadona",
    "elcorteingles", "renfe", "endesa", "iberdrola", "movistar", "vodafone", "orange",
    "bankofamerica", "dhl", "chase", "wellsfargo", "citibank", "hsbc", "barclays", "stripe",
    "americanexpress", "mastercard", "visa", "fedex", "walmart", "instagram", "snapchat",
]
PHISH_KEYWORDS = (
    "login", "secure", "verify", "verification", "account", "update", "billing", "session",
    "signin", "wallet", "confirm", "recover", "unlock", "suspended", "alert", "password",
    "support", "invoice", "payment", "validate",
)
ABUSED_TLDS = {"xyz", "top", "online", "site", "club", "info", "click", "work", "zip", "mov", "tk", "gq", "cf", "ml", "buzz", "icu", "rest", "monster"}
OFFICIAL_DOMAINS = {
    "google.com", "microsoft.com", "apple.com", "amazon.com", "paypal.com", "netflix.com",
    "facebook.com", "instagram.com", "whatsapp.com", "telegram.org", "github.com", "gitlab.com",
    "dropbox.com", "adobe.com", "oracle.com", "cisco.com", "santander.es", "bbva.es",
    "caixabank.es", "sabadell.es", "bankinter.com", "unicaja.es", "ing.es", "correos.es",
    "dhl.com", "fedex.com", "ups.com", "microsoftonline.com", "office.com", "icloud.com",
    "steampowered.com", "discord.com", "spotify.com", "tiktok.com", "twitter.com", "linkedin.com",
    "yahoo.com", "binance.com", "coinbase.com", "metamask.io", "airbnb.com", "booking.com",
    "uber.com", "glovoapp.com", "mercadona.es", "elcorteingles.es", "renfe.com", "endesa.com",
    "iberdrola.es", "movistar.es", "vodafone.es", "orange.es", "bankofamerica.com", "chase.com",
    "wellsfargo.com", "citibank.com", "hsbc.com", "barclays.co.uk", "stripe.com", "americanexpress.com",
    "mastercard.com", "visa.com", "walmart.com", ".bankofamerica.com",
}


def _homoglyph_normalize(label: str) -> str:
    s = label.lower()
    s = s.replace("rn", "m").replace("vv", "w")
    table = str.maketrans({"0": "o", "1": "i", "l": "i", "3": "e", "5": "s", "7": "t", "4": "a", "@": "a", "$": "s"})
    return s.translate(table)


def _levenshtein(a: str, b: str) -> int:
    if a == b:
        return 0
    if len(a) < len(b):
        a, b = b, a
    prev = list(range(len(b) + 1))
    for i, ca in enumerate(a, 1):
        cur = [i]
        for j, cb in enumerate(b, 1):
            cur.append(min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (ca != cb)))
        prev = cur
    return prev[-1]


DICT_WORDS = set(
    (
        "silver golden river mountain ocean forest garden bridge castle tower harbor valley summer winter "
        "spring autumn morning evening night light shadow thunder storm cloud wind rain snow sun moon star "
        "sky sea lake island beach desert field hill rock stone iron steel gold wood glass water fire earth "
        "air house home door window room wall floor roof garden kitchen table chair bed lamp clock key "
        "car train plane ship boat bike road street city town village country world planet space time day "
        "week month year hour minute second moment life love hope dream power energy force speed motion "
        "sound music voice song dance color red blue green black white yellow orange purple brown pink gray"
        "apple berry cherry grape lemon melon peach pear plum olive mango banana orange lion tiger eagle hawk "
        "wolf bear fox deer horse camel whale dolphin shark bird fish snake mouse rabbit dog cat "
        "king queen prince princess knight hero friend family mother father brother sister child baby "
        "happy lucky sunny windy rainy cloudy bright dark warm cool cold hot mild fresh sweet soft hard "
        "quick swift bold calm brave wise kind great small large long short high low deep wide narrow "
        "open close start stop first last next new old young early late free easy fast slow strong weak "
        "best top prime grand royal central united national global local modern simple clean smart "
        "secure safe trust true real pure clear pure digital instant direct online network system server "
        "cloud data mail shop store market news video music photo game social media health travel hotel "
        "bank finance money pay card account login update service portal support help center tech mobile "
        "phone smart home auto city town state north south east west upper lower inner outer "
    ).split()
)


def dictionary_dga_score(domain: str, benign_rank: int | None = None) -> float:
    """DGA de diccionario: etiqueta = dos palabras inglesas concatenadas (+digitos).
    Solo aplica si el dominio NO esta en el ranking benigno <=100k (fail-safe FPR)."""
    if benign_rank is not None and benign_rank <= 100000:
        return 0.0
    d = domain.lower().strip(".")
    parts = d.split(".")
    if len(parts) < 2:
        return 0.0
    apex = parts[-2]
    base = apex.rstrip("0123456789")
    if not base.isalpha() or not (9 <= len(base) <= 26) or len(apex) > 30:
        return 0.0
    # buscar particion en dos palabras del lexico generico
    for i in range(3, len(base) - 2):
        a, b = base[:i], base[i:]
        if a in DICT_WORDS and b in DICT_WORDS:
            return 0.95 if base == apex else 0.93
        if a in DICT_WORDS and b.endswith("s") and b[:-1] in DICT_WORDS:
            return 0.92
    return 0.0


def phishing_score(domain: str, benign_rank: int | None = None) -> float:
    """Detector heuristico de phishing/typosquatting/homoglifos (0..100)."""
    d = domain.lower().strip(".")
    if not d or "." not in d:
        return 0.0
    if d in OFFICIAL_DOMAINS:
        return 0.0
    OFFICIAL_SUFFIXES = (
        ".google.com", ".googleapis.com", ".gstatic.com", ".googleusercontent.com",
        ".microsoft.com", ".microsoftonline.com", ".office.com", ".office365.com", ".live.com", ".windows.net", ".msn.com",
        ".apple.com", ".icloud.com", ".mzstatic.com", ".cdn-apple.com",
        ".amazon.com", ".amazonaws.com", ".cloudfront.net", ".paypal.com", ".netflix.com",
        ".facebook.com", ".instagram.com", ".whatsapp.com", ".github.com", ".githubusercontent.com",
        ".dropbox.com", ".adobe.com", ".oracle.com", ".cisco.com", ".santander.es", ".bbva.es",
        ".caixabank.es", ".sabadell.es", ".bankinter.com", ".correos.es", ".dhl.com", ".fedex.com", ".ups.com",
        ".bankofamerica.com", ".chase.com", ".wellsfargo.com", ".citibank.com", ".hsbc.com", ".stripe.com",
    )
    if d.endswith(OFFICIAL_SUFFIXES):
        return 0.0
    labels = d.split(".")
    reg = ".".join(labels[-2:])
    if reg in OFFICIAL_DOMAINS:
        return 0.0
    apex = labels[-2]
    tld = labels[-1]
    raw_labels = "".join(labels[:-1])
    norm = _homoglyph_normalize(raw_labels)
    norm_apex = _homoglyph_normalize(apex)
    raw_d = d
    score = 0.0
    # Marca embebida en cualquier etiqueta (no TLD), exacta o normalizada por homoglifos
    embedded_brand = any((b in raw_labels) or (b in norm) for b in PHISH_BRANDS if len(b) >= 4 or b == "dhl")
    keyword = any((k in raw_d) or (k in norm) or (k in _homoglyph_normalize(d)) for k in PHISH_KEYWORDS)
    # Levenshtein <=2 contra marcas sobre el apex (typosquatting)
    typo = False
    if not embedded_brand and 3 <= len(apex) <= 20:
        for b in PHISH_BRANDS:
            if abs(len(norm_apex) - len(b)) <= 2 and _levenshtein(norm_apex, b) <= 2:
                typo = True
                break
    tld_bad = tld in ABUSED_TLDS
    if embedded_brand and keyword:
        score += 55
    elif embedded_brand and tld_bad:
        score += 45
    elif embedded_brand:
        score += 25
    if typo and keyword:
        score += 55
    elif typo:
        score += 40
    if keyword and tld_bad:
        score += 25
    if benign_rank is not None and benign_rank <= 100000 and not (embedded_brand or typo):
        score -= 30
    return float(max(0.0, min(100.0, score)))


def fast_flux_score(answers, ip2asn=None) -> float:
    """Multiples IPs en >=3 ASNs o TTL<60 con >=4 IPs -> puntuacion alta."""
    if not answers:
        return 0.0
    ips = []
    ttl = None
    asns = set()
    if isinstance(answers, dict):
        ips = answers.get("ips") or []
        ttl = answers.get("ttl")
        asns = set(answers.get("asns") or [])
    elif isinstance(answers, list):
        for a in answers:
            if isinstance(a, str):
                ips.append(a)
            elif isinstance(a, dict):
                if a.get("ip"):
                    ips.append(a["ip"])
                if a.get("ttl") is not None and ttl is None:
                    ttl = a.get("ttl")
                if a.get("asn") is not None:
                    asns.add(str(a["asn"]))
    ips = [str(x) for x in ips if x]
    if ip2asn is not None:
        for ip in ips:
            try:
                info = ip2asn(ip)
                if info and info.get("asn"):
                    asns.add(str(info["asn"]))
            except Exception:
                pass
    score = 0.0
    if len(asns) >= 3:
        score = 85.0 + min(10.0, (len(asns) - 3) * 2.0)
    elif len(asns) == 2 and len(ips) >= 3:
        score = 55.0
    try:
        ttl_n = int(ttl) if ttl is not None else None
    except Exception:
        ttl_n = None
    if ttl_n is not None and ttl_n < 60 and len(ips) >= 4:
        score = max(score, 78.0)
    return float(score)


def beacon_jitter_score(beacon) -> float:
    if not isinstance(beacon, dict):
        return 0.0
    try:
        cv = float(beacon.get("cv", 1.0))
    except Exception:
        return 0.0
    if cv <= 0.22 and beacon.get("count", 3) >= 3:
        return 90.0
    if cv <= 0.3:
        return 60.0
    return 0.0


BEHAVIOR_FEATURES = [
    "event_count",
    "unique_processes",
    "unique_domains",
    "unique_ips",
    "unique_asns",
    "suspicious_cmds",
    "lsass_access",
    "remote_thread",
    "registry_persist",
    "ja4_unknown",
    "snort_alerts",
]


def behavior_features(feats: dict) -> list[float]:
    return [float(feats.get(k, 0.0)) for k in BEHAVIOR_FEATURES]


# ------------------------------- Engines -----------------------------------

SUSP_CMD = re.compile(
    r"(-enc|-encodedcommand|frombase64string|downloadstring|iex\s*\(|invoke-expression|"
    r"certutil.*urlcache|bitsadmin|mshta|regsvr32.*scrobj|wmic.*process.*call\s+create|"
    r"powershell.*-(w|windowstyle)\s+hidden|vssadmin.*delete|cipher\s+/w)",
    re.IGNORECASE,
)


class XdrEngines:
    def __init__(self):
        self.models = {
            "dga": OnnxModel("dga", ONNX / "dga_charcnn.onnx", ONNX / "dga_meta.json"),
            "tunnel": OnnxModel("tunnel", ONNX / "tunnel_lgbm.onnx", ONNX / "tunnel_meta.json"),
            "pe": OnnxModel("pe", ONNX / "pe_static.onnx", ONNX / "pe_meta.json"),
            "behavior": OnnxModel("behavior", ONNX / "behavior_iforest.onnx", ONNX / "behavior_meta.json"),
        }
        # YARA se carga BAJO DEMANDA (TTL 120 s) para no retener ~80 MB en RAM
        # cuando solo se analizan dominios DNS. Nunca se escanea DNS con YARA.
        self.yara_rules = None
        self.yara_error = None
        self._yara_lock = threading.Lock()
        self._yara_loaded_at = 0.0
        self.yara_last_scan = 0.0
        self.sigma = load_json(RULES / "sigma_compiled.json", {"rules": []}) or {"rules": []}
        try:
            self.benign = sqlite3.connect(f"file:{INTEL / 'benign_rank.db'}?mode=ro", uri=True, timeout=1.0)
            self.benign.execute("SELECT 1 FROM domains LIMIT 1")
        except Exception:
            self.benign = None
        try:
            self.ip2asn = sqlite3.connect(f"file:{INTEL / 'ip2asn.db'}?mode=ro", uri=True, timeout=1.0)
            self.ip2asn.execute("SELECT 1 FROM ranges LIMIT 1")
        except Exception:
            self.ip2asn = None
        try:
            self.iocs = sqlite3.connect(f"file:{INTEL / 'iocs.db'}?mode=ro", uri=True, timeout=1.0)
            self.iocs.execute("SELECT 1 FROM iocs LIMIT 1")
        except Exception:
            self.iocs = None
        try:
            self.rag = sqlite3.connect(f"file:{INTEL / 'rag_cyber.db'}?mode=ro", uri=True, timeout=1.0)
            self.rag.execute("SELECT 1 FROM docs LIMIT 1")
        except Exception:
            self.rag = None

    # ---- TI lookups ----
    def benign_rank(self, domain: str) -> int | None:
        if not self.benign:
            return None
        try:
            d = domain.lower().strip(".")
            parts = d.split(".")
            for i in range(len(parts) - 1):
                cand = ".".join(parts[i:])
                row = self.benign.execute(
                    "SELECT rank FROM domains WHERE domain=?", (cand,)
                ).fetchone()
                if row:
                    return int(row[0])
        except Exception:
            pass
        return None

    def ip_asn(self, ip: str) -> dict | None:
        if not self.ip2asn:
            return None
        try:
            import ipaddress

            n = int(ipaddress.IPv4Address(ip))
            row = self.ip2asn.execute(
                "SELECT asn,country,org FROM ranges WHERE start<=? AND end>=? LIMIT 1", (n, n)
            ).fetchone()
            if row:
                return {"asn": row[0], "country": row[1], "org": row[2]}
        except Exception:
            pass
        return None

    def ioc_lookup(self, indicator: str) -> list[tuple]:
        """Busqueda EXACTA indexada (0 LIKE '%x%'): dominio, apex e IP."""
        if not self.iocs:
            return []
        ind = (indicator or "").lower().strip().strip(".")
        if not ind:
            return []
        cands = [ind]
        parts = ind.split(".")
        if len(parts) > 2:
            cands.append(".".join(parts[-2:]))
        if len(parts) > 3:
            cands.append(".".join(parts[-3:]))
        out = []
        seen = set()
        try:
            for c in cands:
                rows = self.iocs.execute(
                    "SELECT source, type, detail FROM iocs WHERE indicator = ? LIMIT 5", (c,)
                ).fetchall()
                for r in rows:
                    key = (r[0], r[1], r[2])
                    if key not in seen:
                        seen.add(key)
                        out.append(r)
                if len(out) >= 5:
                    break
        except Exception:
            return out
        return out[:5]

    def rag_search(self, query: str, limit: int = 3) -> list[dict]:
        if not self.rag:
            return []
        try:
            toks = [t for t in re.findall(r"[A-Za-z0-9_.-]+", query) if len(t) > 2][:8]
            if not toks:
                return []
            q = " OR ".join(toks)
            rows = self.rag.execute(
                "SELECT source, ref, title, snippet(docs, 3, '', '', '...', 12) FROM docs WHERE docs MATCH ? LIMIT ?",
                (q, limit),
            ).fetchall()
            return [
                {"source": r[0], "ref": r[1], "title": r[2], "snippet": r[3]}
                for r in rows
            ]
        except Exception:
            return []

    # ---- ONNX wrappers ----
    def dga_score(self, domain: str) -> dict:
        m = self.models["dga"]
        if not m.available or np is None:
            return {"available": False, "score": 0.0}
        ids = np.array([encode_domain(domain)], dtype=np.int64)
        lex = np.array([domain_lexical_features(domain)], dtype=np.float32)
        feeds = {}
        specs = m.session.get_inputs()
        for spec in specs:
            nm = spec.name.lower()
            if "int64" in str(spec.type) or "id" in nm or "token" in nm or "seq" in nm:
                feeds[spec.name] = ids.astype(np.int64)
            else:
                feeds[spec.name] = lex.astype(np.float32)
        res = m.predict(feeds)
        if not res.get("available"):
            return {"available": False, "score": 0.0}
        raw = res["raw"][0]
        try:
            logit = float(np.asarray(raw).reshape(-1)[-1])
            score = 1.0 / (1.0 + math.exp(-max(-30.0, min(30.0, logit))))
        except Exception:
            score = 0.0
        return {"available": True, "score": round(score, 4), "logit": round(logit, 3), "latency_ms": res["latency_ms"]}

    @staticmethod
    def _prob_class1(raw: list) -> float:
        """Extrae P(clase 1) de salidas LightGBM/ONNX (mapa, secuencia o vector)."""
        for arr in raw:
            if isinstance(arr, list) and arr and isinstance(arr[0], dict):
                m = arr[0]
                for k in (1, "1", np.int64(1) if np is not None else 1):
                    if k in m:
                        return float(m[k])
                vals = list(m.values())
                if len(vals) >= 2:
                    return float(vals[1])
            a = np.asarray(arr)
            if a.ndim == 2 and a.shape[1] == 2:
                return float(a[0][1])
            if a.ndim == 1 and a.shape[0] == 2 and a.dtype.kind == "f":
                return float(a[1])
        for arr in raw:
            a = np.asarray(arr)
            if a.dtype.kind == "f":
                return float(a.reshape(-1)[-1])
        return 0.0

    def tunnel_score(self, domain: str, meta: dict | None = None) -> dict:
        m = self.models["tunnel"]
        if not m.available or np is None:
            return {"available": False, "score": 0.0}
        x = np.array([tunnel_features(domain, meta)], dtype=np.float32)
        feeds = {m.input_names[0]: x}
        res = m.predict(feeds)
        if not res.get("available"):
            return {"available": False, "score": 0.0}
        score = self._prob_class1(res["raw"])
        return {"available": True, "score": round(score, 4), "latency_ms": res["latency_ms"]}

    def pe_score(self, x: list[float]) -> dict:
        m = self.models["pe"]
        if not m.available or np is None:
            return {"available": False, "score": 0.0}
        x_arr = np.array([x], dtype=np.float32)
        feeds = {m.input_names[0]: x_arr}
        res = m.predict(feeds)
        if not res.get("available"):
            return {"available": False, "score": 0.0}
        score = self._prob_class1(res["raw"])
        return {"available": True, "score": round(score, 4), "latency_ms": res["latency_ms"]}

    def behavior_score(self, feats: dict) -> dict:
        m = self.models["behavior"]
        if not m.available or np is None:
            return {"available": False, "score": 0.0}
        x = np.array([behavior_features(feats)], dtype=np.float32)
        feeds = {m.input_names[0]: x}
        res = m.predict(feeds)
        if not res.get("available"):
            return {"available": False, "score": 0.0}
        raw = res["raw"]
        names = [o.name for o in m.session.get_outputs()]
        sample = None
        if "score_samples" in names:
            sample = float(np.asarray(raw[names.index("score_samples")]).reshape(-1)[0])
        elif "scores" in names:
            sample = float(np.asarray(raw[names.index("scores")]).reshape(-1)[0])
        else:
            sample = -0.5
        # score_samples tipico: normal ~ -0.45..-0.6; anomalo mas negativo (< -0.65)
        score = max(0.0, min(1.0, (-sample - 0.55) / 0.25))
        return {"available": True, "score": round(score, 4), "score_samples": round(sample, 4), "latency_ms": res["latency_ms"]}

    # ---- YARA (lazy TTL 120 s) / Sigma ----
    def _ensure_yara(self):
        if yara is None:
            return None
        now = time.time()
        with self._yara_lock:
            if self.yara_rules is not None and (now - self._yara_loaded_at) > 120.0:
                # TTL expirado: recargar para recoger core.yarac actualizado
                self.yara_rules = None
            if self.yara_rules is None:
                try:
                    p = RULES / "yara" / "core.yarac"
                    if p.exists():
                        from xdr_integrity import IntegrityVerifier

                        ok_y, det_y = IntegrityVerifier().verify(p)
                        if not ok_y:
                            self.yara_error = f"integridad SHA-256 rechazada: {det_y}"
                        else:
                            self.yara_rules = yara.load(str(p))
                            self._yara_loaded_at = now
                except Exception as exc:
                    self.yara_error = str(exc)
                        
            return self.yara_rules

    def maybe_unload_yara(self) -> None:
        """Libera las reglas si no hay escaneos de archivos en 120 s."""
        with self._yara_lock:
            if self.yara_rules is not None and (time.time() - self.yara_last_scan) > 120.0:
                self.yara_rules = None

    def yara_scan(self, data: bytes) -> list[str]:
        rules = self._ensure_yara()
        self.yara_last_scan = time.time()
        if not rules:
            return []
        try:
            return [m.rule for m in rules.match(data=data, timeout=2)]
        except Exception:
            return []

    def yara_scan_file(self, path: str) -> list[str]:
        rules = self._ensure_yara()
        self.yara_last_scan = time.time()
        if not rules:
            return []
        try:
            return [m.rule for m in rules.match(path, timeout=2)]
        except Exception:
            return []

    def sigma_match(self, event: dict) -> list[str]:
        """Sigma: listas = OR (AND solo con |all); soporta filter y not filter."""
        hits = []
        ev = {str(k).lower(): v for k, v in (event or {}).items()}
        text = " ".join(str(v) for v in ev.values()).lower()

        def eval_field(field: str, pat) -> bool:
            parts = field.split("|")
            fname = parts[0].lower()
            mods = [p.lower() for p in parts[1:]]
            val = ev.get(fname)
            if val is None:
                # buscar en cualquier campo del evento
                cand = [str(v).lower() for v in ev.values()]
                val_s = " ".join(cand)
            else:
                val_s = str(val).lower()
            patterns = pat if isinstance(pat, list) else [pat]
            use_all = "all" in mods
            matched_any = False
            matched_all = True
            for p in patterns:
                ps = str(p).lower()
                if "contains" in mods or "contains" not in mods:
                    needle = ps.strip("*")
                    m = needle in val_s if needle else True
                if "startswith" in mods:
                    m = val_s.startswith(ps.strip("*"))
                if "endswith" in mods:
                    m = val_s.endswith(ps.strip("*"))
                if "re" in mods:
                    try:
                        m = re.search(ps, val_s) is not None
                    except Exception:
                        m = False
                if m:
                    matched_any = True
                else:
                    matched_all = False
            return matched_all if use_all else matched_any

        for rule in (self.sigma.get("rules") or [])[:500]:
            det = rule.get("detection") or {}
            ok = True
            filters_matched = []
            for key, spec in det.items():
                if key in ("condition", "timeframe") or not isinstance(spec, dict):
                    continue
                is_filter = key == "filter" or key.startswith("filter_")
                cur = True
                for field, pat in spec.items():
                    if not eval_field(field, pat):
                        cur = False
                        break
                if is_filter:
                    filters_matched.append((key, cur))
                elif not cur:
                    ok = False
                    break
            if not ok:
                continue
            cond = str(det.get("condition", "")).lower()
            if filters_matched:
                for fk, fm in filters_matched:
                    if f"not {fk.lower()}" in cond or "not filter" in cond:
                        if fm:
                            ok = False
                            break
                    elif fm:
                        ok = False
                        break
            if ok:
                hits.append(rule.get("title", rule.get("id", "sigma")))
        return hits

    def status(self) -> dict:
        return {
            "models": {
                k: {
                    "available": m.available,
                    "load_ms": round(m.load_ms, 2),
                    "error": m.error,
                }
                for k, m in self.models.items()
            },
            "yara": bool(self.yara_rules) or (RULES / "yara" / "core.yarac").exists(),
            "yara_loaded": bool(self.yara_rules),
            "yara_lazy_ttl_s": 120,
            "sigma_rules": len(self.sigma.get("rules") or []),
            "benign_db": bool(self.benign),
            "ip2asn_db": bool(self.ip2asn),
            "ioc_db": bool(self.iocs),
            "rag_db": bool(self.rag),
        }
