"""Fortress XDR v4.1 - grafo dirigido temporal y deteccion de Kill Chains."""
from __future__ import annotations

import threading
import time
from collections import defaultdict, deque

WINDOW_SECONDS = 900  # 15 min


class TemporalGraph:
    def __init__(self, window: int = WINDOW_SECONDS):
        self.window = window
        self.lock = threading.RLock()
        # node_id -> {"type": str, "attrs": dict, "ts": float}
        self.nodes: dict[str, dict] = {}
        # edge list: (src, dst, label, ts)
        self.edges: deque = deque()
        self.adj: dict[str, set[str]] = defaultdict(set)
        self._emitted: dict[tuple, float] = {}

    def _prune(self, now: float) -> None:
        cutoff = now - self.window
        while self.edges and self.edges[0][3] < cutoff:
            src, dst, _, _ = self.edges.popleft()
        # rebuild adj from remaining edges
        adj: dict[str, set[str]] = defaultdict(set)
        for src, dst, _, _ in self.edges:
            adj[src].add(dst)
        self.adj = adj
        dead = [k for k, v in self.nodes.items() if v["ts"] < cutoff]
        for k in dead:
            self.nodes.pop(k, None)
        dead_em = [k for k, ts in self._emitted.items() if ts < cutoff]
        for k in dead_em:
            self._emitted.pop(k, None)

    def add_node(self, nid: str, ntype: str, attrs: dict | None = None, ts: float | None = None) -> None:
        now = ts or time.time()
        with self.lock:
            self.nodes[nid] = {"type": ntype, "attrs": attrs or {}, "ts": now}

    def add_edge(self, src: str, dst: str, label: str, ts: float | None = None) -> None:
        now = ts or time.time()
        with self.lock:
            self._prune(now)
            self.edges.append((src, dst, label, now))
            self.adj[src].add(dst)

    def ingest(self, event: dict) -> list[dict]:
        """Ingiere un evento normalizado y devuelve kill chains detectadas."""
        now = event.get("ts") or time.time()
        etype = event.get("type", "event")
        findings: list[dict] = []
        with self.lock:
            if etype == "process":
                p = f"proc:{event.get('pid', event.get('image', 'unknown'))}"
                self.add_node(p, "Process", {"image": event.get("image"), "cmdline": event.get("cmdline")}, now)
                parent = event.get("parent")
                if parent:
                    par = f"proc:{parent}"
                    self.add_node(par, "Process", {}, now)
                    self.add_edge(par, p, "spawned", now)
                dom = event.get("domain")
                if dom:
                    d = f"domain:{dom.lower()}"
                    self.add_node(d, "Domain", {}, now)
                    self.add_edge(p, d, "resolved", now)
                ip = event.get("ip")
                if ip:
                    i = f"ip:{ip}"
                    self.add_node(i, "IP", {}, now)
                    self.add_edge(p, i, "connected", now)
                if event.get("suspicious_cmd"):
                    findings.append(self._finding("suspicious_process", event, now))
            elif etype == "dns":
                dom = (event.get("domain") or "").lower()
                if dom:
                    d = f"domain:{dom}"
                    self.add_node(d, "Domain", {"score": event.get("score", 0)}, now)
                    src = f"proc:{event.get('pid', 'unknown')}"
                    self.add_edge(src, d, "dns_query", now)
            elif etype == "network":
                ip = event.get("ip")
                if ip:
                    i = f"ip:{ip}"
                    self.add_node(i, "IP", {}, now)
                    asn = event.get("asn")
                    if asn:
                        a = f"asn:{asn}"
                        self.add_node(a, "ASN", {}, now)
                        self.add_edge(i, a, "belongs_to", now)
                    src = f"proc:{event.get('pid', 'unknown')}"
                    self.add_edge(src, i, "connected", now)
            elif etype == "ja4":
                fp = event.get("ja4")
                if fp:
                    j = f"ja4:{fp}"
                    self.add_node(
                        j,
                        "JA4",
                        {"known": event.get("known", False), "malicious": bool(event.get("malicious", False))},
                        now,
                    )
                    if event.get("pid") is not None:
                        src = f"proc:{event.get('pid')}"
                        self.add_edge(src, j, "tls_clienthello", now)
            elif etype == "file":
                fpath = event.get("path")
                if fpath:
                    fnode = f"file:{fpath}"
                    self.add_node(fnode, "File", {}, now)
                    src = f"proc:{event.get('pid', event.get('image', 'unknown'))}"
                    self.add_edge(src, fnode, "created", now)
            elif etype == "registry":
                key = event.get("key")
                if key:
                    rnode = f"registry:{key}"
                    self.add_node(rnode, "Registry", {}, now)
                    src = f"proc:{event.get('pid', event.get('image', 'unknown'))}"
                    self.add_edge(src, rnode, "wrote", now)
            elif etype == "alert":
                a = f"alert:{event.get('id', event.get('sig', 'snort'))}"
                self.add_node(a, "Alert", {}, now)
                src = f"proc:{event.get('pid', event.get('src_ip', 'unknown'))}"
                self.add_edge(src, a, "triggered", now)
            else:
                pass
            findings.extend(self._detect_chains(now))
        return findings

    def _neighbors(self, node: str, max_depth: int = 4) -> dict[str, set[str]]:
        out: dict[str, set[str]] = {}
        frontier = {node}
        for _ in range(max_depth):
            nxt = set()
            for n in frontier:
                if n not in out:
                    out[n] = set()
                for m in self.adj.get(n, ()):
                    if m not in out:
                        out[m] = set()
                        nxt.add(m)
                    out[n].add(m)
            if not nxt:
                break
            frontier = nxt
        return out

    def _detect_chains(self, now: float) -> list[dict]:
        findings = []
        # 1) Process -> Domain (DGA/high) -> IP/ASN -> Alert/Persistence/Malicious JA4
        for p, info in list(self.nodes.items()):
            if info["type"] != "Process" or p == "proc:unknown":
                continue
            chain = self._neighbors(p, 4)
            domains = [n for n in chain if n.startswith("domain:")]
            ips = [n for n in chain if n.startswith("ip:")]
            asns = [n for n in chain if n.startswith("asn:")]
            alerts = [n for n in chain if n.startswith("alert:")]
            files = [n for n in chain if n.startswith("file:")]
            regs = [n for n in chain if n.startswith("registry:")]
            ja4s = [n for n in chain if n.startswith("ja4:")]
            suspicious_domains = [
                d for d in domains if float((self.nodes.get(d, {}).get("attrs") or {}).get("score", 0) or 0) >= 45
            ]
            malicious_ja4 = [
                j for j in ja4s if bool((self.nodes.get(j, {}).get("attrs") or {}).get("malicious"))
            ]
            has_threat = bool(alerts or suspicious_domains or malicious_ja4)
            if has_threat and len(domains) >= 2 and (ips or alerts) and (len(asns) >= 1 or files or regs or malicious_ja4):
                sig = ("kill_chain_multi_step", p, len(alerts), len(suspicious_domains), len(regs))
                if sig not in self._emitted:
                    self._emitted[sig] = now
                    findings.append(
                        {
                            "kind": "kill_chain_multi_step",
                            "steps": [
                                "process",
                                f"{len(domains)} domains",
                                f"{len(ips)} ips",
                                f"{len(asns)} asns",
                                "alert" if alerts else ("file" if files else ("registry" if regs else "ja4")),
                            ],
                            "process": p,
                            "domains": len(domains),
                            "ips": len(ips),
                            "ts": now,
                        }
                    )
            if alerts and (files or regs) and (domains or ips):
                sig2 = ("kill_chain_alert_with_persistence", p, len(alerts), len(regs), len(files))
                if sig2 not in self._emitted:
                    self._emitted[sig2] = now
                    findings.append(
                        {
                            "kind": "kill_chain_alert_with_persistence",
                            "steps": ["alert", "persistence", "network"],
                            "process": p,
                            "ts": now,
                        }
                    )
        uniq = {}
        for f in findings:
            key = (f["kind"], f.get("process"))
            uniq[key] = f
        return list(uniq.values())

    def _finding(self, kind: str, event: dict, now: float) -> dict:
        return {"kind": kind, "process": f"proc:{event.get('pid', event.get('image'))}", "ts": now}

    def snapshot(self) -> dict:
        with self.lock:
            return {
                "nodes": len(self.nodes),
                "edges": len(self.edges),
                "types": sorted({v["type"] for v in self.nodes.values()}),
            }
