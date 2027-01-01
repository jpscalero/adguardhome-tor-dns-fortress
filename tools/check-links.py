#!/usr/bin/env python3
"""Valida enlaces relativos (ficheros y anclas #... ) en todos los .md del repo.

Uso: python tools/check-links.py
Sale con codigo 1 si encuentra algun enlace relativo o ancla rota.
Ignora enlaces externos (http/https/mailto/...), bloques y fragmentos de codigo.
"""
import re
import sys
import urllib.parse
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP_DIRS = {'.git', 'node_modules', 'dist', '.pytest_cache'}
FENCE_RE = re.compile(r'```.*?```', re.S)
INLINE_RE = re.compile(r'`[^`\n]*`')
LINK_RE = re.compile(r'!?\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)')
REF_RE = re.compile(r'^\s*\[[^\]]+\]:\s*(\S+)', re.M)
EXTERNAL_RE = re.compile(r'^[a-zA-Z][a-zA-Z0-9+.-]*:')


def strip_code(text: str) -> str:
    text = FENCE_RE.sub('', text)
    return INLINE_RE.sub('', text)


def slugify(heading: str) -> str:
    h = heading.strip()
    h = re.sub(r'[`*_~]', '', h)
    h = h.strip().lower()
    out = []
    for ch in h:
        if ch.isalnum() or ch in (' ', '-', '_'):
            out.append(ch)
    s = ''.join(out).strip()
    return re.sub(r'\s+', '-', s)


def anchors_of(path: Path) -> set:
    text = strip_code(path.read_text(encoding='utf-8'))
    anchors = set()
    counts = {}
    for line in text.splitlines():
        m = re.match(r'^#{1,6}\s+(.*?)\s*#*\s*$', line)
        if m:
            raw = re.sub(r'<[^>]+>', '', m.group(1))
            base = slugify(raw)
            n = counts.get(base, 0)
            counts[base] = n + 1
            anchors.add(base if n == 0 else '%s-%d' % (base, n))
        for am in re.finditer(r'<a[^>]+(?:name|id)=["\']([^"\']+)["\']', line, re.I):
            anchors.add(am.group(1).lower())
        for am in re.finditer(r'\{#([^}]+)\}', line):
            anchors.add(am.group(1).lower())
    return anchors


def rel_target(src: Path, target: str):
    """Devuelve (Path destino o None, ancla o '') o None si es externo."""
    if not target or target.startswith('#') and len(target) == 1:
        return None
    if EXTERNAL_RE.match(target) or target.startswith('//'):
        return None
    if target.startswith('<') or target.startswith('{'):
        return None
    target = target.split('?', 1)[0]
    if '#' in target:
        path_part, anchor = target.split('#', 1)
    else:
        path_part, anchor = target, ''
    path_part = urllib.parse.unquote(path_part)
    anchor = urllib.parse.unquote(anchor)
    if path_part == '':
        return (src, anchor)
    base = ROOT if path_part.startswith('/') else src.parent
    dest = (base / path_part.lstrip('/')).resolve()
    try:
        dest.relative_to(ROOT.resolve())
    except ValueError:
        return ('__outside__', anchor)
    return (dest, anchor)


def main() -> int:
    md_files = sorted(
        p for p in ROOT.rglob('*.md')
        if not any(part in SKIP_DIRS for part in p.relative_to(ROOT).parts)
    )
    anchor_cache = {}
    errors = []
    checked = 0
    for md in md_files:
        rel_src = md.relative_to(ROOT).as_posix()
        text = strip_code(md.read_text(encoding='utf-8'))
        targets = [m.group(1) for m in LINK_RE.finditer(text)]
        targets += [m.group(1) for m in REF_RE.finditer(text)]
        for target in targets:
            res = rel_target(md, target)
            if res is None:
                continue
            checked += 1
            dest, anchor = res
            if str(dest) == '__outside__':
                errors.append('%s: enlace fuera del repo: %s' % (rel_src, target))
                continue
            if not dest.exists():
                # comprobar si existe con otro tamano de mayusculas/minusculas
                errors.append('%s: fichero inexistente: %s' % (rel_src, target))
                continue
            if dest.is_dir():
                continue
            if anchor and dest.suffix.lower() == '.md':
                if dest not in anchor_cache:
                    anchor_cache[dest] = anchors_of(dest)
                if anchor not in anchor_cache[dest] and anchor.lower() not in anchor_cache[dest]:
                    errors.append('%s: ancla inexistente: %s' % (rel_src, target))
    if errors:
        print('ENLACES ROTOS: %d (de %d comprobados en %d ficheros .md)' % (len(errors), checked, len(md_files)))
        for e in errors:
            print('  - ' + e)
        return 1
    print('OK: %d enlaces relativos y anclas validos en %d ficheros .md (0 rotos).' % (checked, len(md_files)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
