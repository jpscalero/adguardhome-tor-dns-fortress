#!/usr/bin/env python3
"""Valida cobertura y calidad i18n: 12 idiomas por familia, sin stubs ni versiones congeladas.

Uso: python tools/check-i18n.py [--verbose]
Sale con codigo 1 si falta algun idioma, falta la barra selectora de 12,
hay marcadores de resumen/stub, no hay paridad estructural minima con el
documento base espanol o los documentos versionados no anuncian la version actual.
"""
import collections
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LANGS = ['es', 'en', 'fr', 'zh', 'ru', 'pt', 'pl', 'it', 'ar', 'el', 'sv', 'de']
NON_ES = [l for l in LANGS if l != 'es']
SKIP_DIRS = {'.git', 'node_modules', 'dist', '.pytest_cache'}
LANG_FILE_RE = re.compile(r'^(.*?)(?:\.(en|fr|zh|ru|pt|pl|it|ar|el|sv|de))?\.md$')
FENCE_RE = re.compile(r'```.*?```', re.S)
INLINE_RE = re.compile(r'`[^`\n]*`')
VERSIONED = {'README', 'AUDITORIA', 'CHANGELOG', 'docs/RELEASE-NOTES'}

STUB_MARKERS = [
    'Kurzfassung auf Deutsch', 'Übersetzte Kurzfassung', 'Vollständiges Dokument auf Spanisch',
    'översatt sammanfattning', 'Fullständigt dokument på spanska', 'Översatt sammanfattning',
    'μεταφρασμένη σύνοψη', 'Συνοπτική μετάφραση', 'Περίληψη στα ελληνικά',
    'Resumen traducido', 'Resumo traduzido', 'Résumé traduit', 'Riepilogo tradotto',
    'Tłumaczone streszczenie', 'Сокращённый перевод', '简短摘要', 'ملخص مترجم',
    'This translation is based on version 2.2.3', 'Cette traduction est basée sur la version 2.2.3',
    'Esta traducción se basa en la versión 2.2.3', 'Esta tradução é baseada na versão 2.2.3',
    'Diese Übersetzung basiert auf Version 2.2.3', 'Denna översättning baseras på version 2.2.3',
    'Αυτή η μετάφραση βασίζεται στην έκδοση 2.2.3', 'Цей переклад базується на версії 2.2.3',
    'To tłumaczenie opiera się na wersji 2.2.3', 'Questa traduzione si basa sulla versione 2.2.3',
    '本译文基于', 'تعتمد هذه الترجمة على',
]


def variant(family: str, lang: str) -> Path:
    return ROOT / ((family + '.md') if lang == 'es' else ('%s.%s.md' % (family, lang)))


def read(p: Path) -> str:
    return p.read_text(encoding='utf-8-sig').replace('\r\n', '\n')


def prose(text: str) -> str:
    """Texto sin bloques de codigo, codigo en linea, URLs ni markdown de enlaces."""
    text = FENCE_RE.sub(' ', text)
    text = INLINE_RE.sub(' ', text)
    text = re.sub(r'\((?:https?://|mailto:|#)[^)\s]*\)', ' ', text)
    text = re.sub(r'\]\([^)\s]+\)', '] ', text)
    text = re.sub(r'[#>*_`|\-\[\]()]', ' ', text)
    return re.sub(r'\s+', ' ', text).strip()


def headings(text: str, level: int = 2) -> int:
    return len(re.findall(r'^%s\s+\S' % ('#' * level), text, re.M))


def paragraphs(text: str) -> int:
    text = FENCE_RE.sub('', text)
    blocks = re.split(r'\n\s*\n', text)
    n = 0
    for b in blocks:
        b = b.strip()
        if not b:
            continue
        if b.startswith('#') and '\n' not in b:
            continue
        if len(prose(b)) < 25:
            continue
        n += 1
    return n


def main() -> int:
    verbose = '--verbose' in sys.argv
    pkg_path = ROOT / 'package.json'
    current_version = json.loads(pkg_path.read_text(encoding='utf-8'))['version'].strip()

    families = collections.defaultdict(set)
    for p in sorted(ROOT.rglob('*.md')):
        rel = p.relative_to(ROOT).as_posix()
        if any(part in SKIP_DIRS for part in p.relative_to(ROOT).parts):
            continue
        if rel.startswith('.github/'):
            continue
        m = LANG_FILE_RE.match(rel)
        if m:
            families[m.group(1)].add(m.group(2) or 'es')

    errors = []
    complete = 0
    for fam in sorted(families):
        present = families[fam]
        missing = [l for l in LANGS if l not in present]
        if missing:
            errors.append('%s: faltan idiomas: %s' % (fam, ', '.join(missing)))
            continue

        base_path = variant(fam, 'es')
        base_txt = read(base_path)
        base_h2 = headings(base_txt)
        base_par = paragraphs(base_txt)
        base_prose = len(prose(base_txt))
        min_h2 = max(1, int(base_h2 * 0.8 + 0.999)) if base_h2 else 0

        fam_ok = True
        for lang in LANGS:
            f = variant(fam, lang)
            if not f.exists():
                errors.append('%s: no existe %s' % (fam, f.name))
                fam_ok = False
                continue
            text = read(f)
            head = '\n'.join(text.splitlines()[:25])

            # Barra selectora de 12 idiomas
            missing_links = [variant(fam, o).name for o in LANGS if o != lang and ('(%s)' % variant(fam, o).name) not in head]
            if missing_links:
                errors.append('%s: %s sin barra de 12 idiomas (faltan %s)' % (fam, f.name, ', '.join(missing_links)))
                fam_ok = False

            if lang == 'es':
                continue

            # 1) Marcadores de stub/resumen o texto congelado
            for marker in STUB_MARKERS:
                if marker.lower() in text.lower():
                    errors.append('%s: %s contiene marcador de stub/resumen: %r' % (fam, f.name, marker))
                    fam_ok = False

            # 2) Paridad estructural con espanol
            h2 = headings(text)
            if h2 < min_h2:
                errors.append('%s: %s tiene %d secciones ## y el espanol %d (minimo %d, 80%%)' % (fam, f.name, h2, base_h2, min_h2))
                fam_ok = False
            par = paragraphs(text)
            min_par = max(1, int(base_par * 0.7)) if base_par else 0
            if par < min_par:
                errors.append('%s: %s tiene %d parrafos y el espanol %d (minimo %d)' % (fam, f.name, par, base_par, min_par))
                fam_ok = False
            pr = len(prose(text))
            min_prose = 0.30 if lang == 'zh' else 0.45
            ratio = (pr / base_prose) if base_prose else 1.0
            if base_prose and ratio < min_prose:
                errors.append('%s: %s ratio de longitud %.2f < %.2f frente al espanol (%d/%d caracteres de prosa)' % (fam, f.name, ratio, min_prose, pr, base_prose))
                fam_ok = False

            # 3) Version actual en documentos versionados
            if fam in VERSIONED:
                if current_version not in text:
                    errors.append('%s: %s no anuncia la version actual %s' % (fam, f.name, current_version))
                    fam_ok = False
                if fam in ('CHANGELOG', 'docs/RELEASE-NOTES'):
                    m_ver = re.search(r'^##\s*\[?v?(\d+\.\d+\.\d+)', text, re.M)
                    if not m_ver or m_ver.group(1) != current_version:
                        errors.append('%s: %s primera seccion de version %s != %s' % (
                            fam, f.name, m_ver.group(1) if m_ver else 'ninguna', current_version))
                        fam_ok = False

        if fam_ok:
            complete += 1
            if verbose:
                print('OK 12/12: %s (h2=%d parrafos=%d prosa=%d)' % (fam, base_h2, base_par, base_prose))

    total = len(families)
    if errors:
        print('I18N INCOMPLETO: %d/%d familias validas (version actual %s)' % (complete, total, current_version))
        for e in errors:
            print('  - ' + e)
        return 1
    print('OK: %d/%d familias con 12 idiomas completos (es, en, fr, zh, ru, pt, pl, it, ar, el, sv, de), sin stubs, con paridad de secciones >=80%% y version %s.' % (complete, total, current_version))
    return 0


if __name__ == '__main__':
    sys.exit(main())
