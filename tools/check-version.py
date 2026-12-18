#!/usr/bin/env python3
"""Consistencia de version entre package.json, CHANGELOG, README, RELEASE-NOTES,
docker-compose e integrity-check.ps1."""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
errors = []


def read(rel):
    p = ROOT / rel
    if not p.exists():
        errors.append('falta %s' % rel)
        return ''
    return p.read_text(encoding='utf-8')


pkg = json.loads(read('package.json'))['version'].strip()
checks = {
    'CHANGELOG.md': r'^## \[(\d+\.\d+\.\d+)\]',
    'CHANGELOG.en.md': r'^## \[(\d+\.\d+\.\d+)\]',
    'README.md': r'Versi[oó]n actual:\s*(\d+\.\d+\.\d+)',
    'README.en.md': r'Current version:\s*(\d+\.\d+\.\d+)',
    'docs/RELEASE-NOTES.md': r'^## (\d+\.\d+\.\d+)',
    'docs/RELEASE-NOTES.en.md': r'^## (\d+\.\d+\.\d+)',
    'docker/docker-compose.yml': r'image:\s*fortress-tor:(\d+\.\d+\.\d+)',
    'scripts/integrity-check.ps1': r"version\s*=\s*'(\d+\.\d+\.\d+)'",
}
for rel, pattern in checks.items():
    text = read(rel)
    m = re.search(pattern, text, re.M)
    if not m:
        errors.append('%s: no se encontro version con patron %s' % (rel, pattern))
        continue
    if m.group(1) != pkg:
        errors.append('%s: version %s != package.json %s' % (rel, m.group(1), pkg))

if errors:
    print('VERSION INCONSISTENTE:')
    for e in errors:
        print('  - ' + e)
    sys.exit(1)
print('OK: version %s coherente en package.json, CHANGELOG (es/en), README (es/en), RELEASE-NOTES (es/en), docker-compose e integrity-check.ps1.' % pkg)
