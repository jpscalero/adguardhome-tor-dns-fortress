"""Fortress XDR v4.5 - detector de DNS Bypass (Sysmon 3 vs Sysmon 22, ventana 300 s)."""
from __future__ import annotations

import ipaddress
import threading
import time
from collections import deque


def _is_public_ip(ip: str) -> bool:
    try:
        a = ipaddress.ip_address(ip)
        if a.is_loopback or a.is_link_local or a.is_multicast or a.is_unspecified:
            return False
        # Rangos privados explicitos (RFC1918, CGNAT, ULA). No usar is_private:
        # en Python 3.13 marca tambien documentacion/TEST-NET como privado.
        for net in (
            "10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "100.64.0.0/10", "169.254.0.0/16",
            "fc00::/7", "fe80::/10", "::1/128", "0.0.0.0/8", "127.0.0.0/8",
        ):
            if a in ipaddress.ip_network(net):
                return False
        return True
    except Exception:
        return False


class DnsBypassDetector:
    """Cruza conexiones salientes con IPs resueltas por DNS (Sysmon 22) en 300 s.

    Si un proceso conecta a una IP publica que no fue resuelta por DNS para ese PID
    (y no es un nodo guarda de Tor ni rango privado), genera DNS_BYPASS_DETECTED.
    """

    def __init__(self, window_s: int = 300, max_items: int = 4096, dedup_s: float = 60.0):
        self.window_s = window_s
        self.max_items = max_items
        self.dedup_s = float(dedup_s)
        self._lock = threading.Lock()
        # (pid, ip) -> timestamp de resolucion DNS
        self._dns: dict[tuple[str, str], float] = {}
        # ip -> ultimo timestamp de resolucion DNS en el host (cache Dnscache de Windows)
        self._dns_ip: dict[str, float] = {}
        # (pid, ip) -> timestamp de ultima alerta emitida
        self._conns: dict[tuple[str, str], float] = {}
        self.alerts = 0
        self.events = deque(maxlen=500)

    def _pid(self, pid) -> str:
        return str(pid if pid is not None else "")

    def note_dns(self, ip: str, pid=None, ts: float | None = None) -> None:
        if not ip:
            return
        now = float(ts if ts is not None else time.time())
        ip_s = str(ip)
        with self._lock:
            self._dns[(self._pid(pid), ip_s)] = now
            self._dns_ip[ip_s] = now
            if len(self._dns) > self.max_items:
                cutoff = now - self.window_s
                self._dns = {k: v for k, v in self._dns.items() if v >= cutoff}
            if len(self._dns_ip) > self.max_items:
                cutoff = now - self.window_s
                self._dns_ip = {k: v for k, v in self._dns_ip.items() if v >= cutoff}

    def note_connection(self, pid, ip: str, ts: float | None = None) -> None:
        now = float(ts if ts is not None else time.time())
        with self._lock:
            self._conns[(self._pid(pid), str(ip))] = now

    def check_connection(
        self,
        pid,
        ip: str,
        domain: str | None = None,
        ts: float | None = None,
        process_name: str = "",
    ) -> list[dict]:
        now = float(ts if ts is not None else time.time())
        p = self._pid(pid)
        ip = str(ip or "")
        findings: list[dict] = []
        if not ip or not _is_public_ip(ip):
            return findings
        if process_name.lower() in ("tor.exe", "tor"):
            return findings
        if domain:
            try:
                ipaddress.ip_address(domain)
            except Exception:
                # dominio resuelto explicitamente: marcar como legitimo
                self.note_dns(ip, pid, now)
                return findings
        with self._lock:
            key = (p, ip)
            dns_ts = self._dns.get(key)
            if dns_ts is None or (now - dns_ts) > self.window_s:
                dns_ts = self._dns_ip.get(ip)
            bypass = dns_ts is None or (now - dns_ts) > self.window_s
            if not bypass:
                return findings
            # evitar alertas duplicadas de la misma conexion en ventana de deduplicacion
            last = self._conns.get(key)
            if last is not None and (now - last) < self.dedup_s:
                return findings
            self._conns[key] = now
            self.alerts += 1
        f = {
            "kind": "DNS_BYPASS_DETECTED",
            "severity": "high",
            "pid": pid,
            "ip": ip,
            "domain": domain or "",
            "process": process_name,
            "ts": now,
            "message": "Conexion a IP publica sin resolucion DNS previa (posible bypass de AdGuard)",
            "score": 85,
        }
        self.events.append(f)
        findings.append(f)
        return findings

    def status(self) -> dict:
        with self._lock:
            return {
                "available": True,
                "window_s": self.window_s,
                "dns_cache": len(self._dns),
                "conns": len(self._conns),
                "alerts": self.alerts,
            }
