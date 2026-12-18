#!/usr/bin/env python3
"""Comprueba la cobertura i18n: cada familia documental tiene 12 idiomas y barra selectora.

Uso: python tools/check-i18n.py [--verbose]
Sale con codigo 1 si falta algun idioma o si un documento no enlaza a los 12.
"""
import collections
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LANGS = ['es', 'en', 'fr', 'zh', 'ru', 'pt', 'pl', 'it', 'ar', 'el', 'sv', 'de']
SKIP_DIRS = {'.git', 'node_modules', 'dist'}
LANG_FILE_RE = re.compile(r'^(.*?)(?:\.(en|fr|zh|ru|pt|pl|it|ar|el|sv|de))?\.md$')


def family_of(rel: str):
    m = LANG_FILE_RE.match(rel)
    if not m:
        return None, None
    return m.group(1), m.group(2) or 'es'


def variant(family: str, lang: str) -> Path:
    return ROOT / (family if lang == 'es' else '%s.%s' % (family, lang)) if False else ROOT / ((family + '.md') if lang == 'es' else ('%s.%s.md' % (family, lang)))


def main() -> int:
    verbose = '--verbose' in sys.argv
    families = collections.defaultdict(set)
    for p in sorted(ROOT.rglob('*.md')):
        rel = p.relative_to(ROOT).as_posix()
        if any(part in SKIP_DIRS for part in p.relative_to(ROOT).parts):
            continue
        if rel.startswith('.github/'):
            continue
        fam, lang = family_of(rel)
        if fam is None:
            continue
        families[fam].add(lang)

    errors = []
    complete = 0
    for fam in sorted(families):
        present = families[fam]
        missing = [l for l in LANGS if l not in present]
        if missing:
            errors.append('%s: faltan idiomas: %s' % (fam, ', '.join(missing)))
            continue
        # barra selectora: cada variante debe enlazar a las 12 variantes
        bar_ok = True
        for lang in LANGS:
            f = variant(fam, lang)
            if not f.exists():
                errors.append('%s: no existe %s' % (fam, f.name))
                bar_ok = False
                continue
            text = f.read_text(encoding='utf-8')
            # solo mirar el principio del documento (cabecera)
            head = '\n'.join(text.splitlines()[:25])
            missing_links = []
            for other in LANGS:
                if other == lang:
                    continue
                target = variant(fam, other).name
                if ('(%s)' % target) not in head:
                    missing_links.append(target)
            if missing_links:
                errors.append('%s: %s sin barra de 12 idiomas (faltan %s)' % (fam, f.name, ', '.join(missing_links)))
                bar_ok = False
        if bar_ok:
            complete += 1
            if verbose:
                print('OK 12/12: %s' % fam)

    total = len(families)
    if errors:
        print('I18N INCOMPLETO: %d/%d familias completas' % (complete, total))
        for e in errors:
            print('  - ' + e)
        return 1
    print('OK: %d/%d familias con 12 idiomas completos (es, en, fr, zh, ru, pt, pl, it, ar, el, sv, de) y barra selectora.' % (complete, total))
    return 0


if __name__ == '__main__':
    sys.exit(main())
