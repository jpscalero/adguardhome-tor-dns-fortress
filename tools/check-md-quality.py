#!/usr/bin/env python3
"""Validador estructural, de enlaces y de calidad lingüistica para Markdown.

Uso:
  python tools/check-md-quality.py
  python tools/check-md-quality.py --root <ruta_wiki> --mode wiki
  python tools/check-md-quality.py --verbose

Sale con codigo 1 ante cualquier error. Ignora bloques cercados (incluidos los
que estan dentro de citas '> ') para las comprobaciones de sintaxis Markdown,
pero analiza su contenido cuando el bloque es Mermaid.
"""
from __future__ import annotations

import argparse
import collections
import re
import sys
from pathlib import Path
from urllib.parse import unquote

LANGS = ('en', 'fr', 'de', 'pt', 'it', 'pl', 'ru', 'zh', 'ar', 'el', 'sv')
SKIP_DIRS = {'.git', 'node_modules', 'dist', '.pytest_cache'}
LANG_ALT = '|'.join(LANGS)
REPO_LANG_RE = re.compile(r'^(?P<base>.+?)\.(?P<lang>' + LANG_ALT + r')\.md$')
WIKI_LANG_RE = re.compile(r'^(?P<base>.+?)-(?P<lang>' + LANG_ALT + r')\.md$')

BROKEN_ES_TARGETS = {
    'README.es.md',
    'INSTALACION-FACIL.es.md',
    'TROUBLESHOOTING.es.md',
    'CHANGELOG.es.md',
}

PLACEHOLDER_RE = re.compile(r'ZQAAQZ|ZQABQZ|__CODE_')
MT_BROKEN_PATTERNS = [
    (r'Meerwasser', 'literal MT roto "Meerwasser"'),
    (r'kaufen\s+Sie', 'literal MT roto "kaufen Sie"'),
    (r'Arbeitsplätze', 'literal MT roto "Arbeitsplätze"'),
    (r'Vermögenswerte', 'literal MT roto "Vermögenswerte"'),
    (r'\bFahrer\b', 'literal MT roto "Fahrer"'),
    (r'\bHafen\b', 'literal MT roto "Hafen"'),
    (r'Client\s+Bonjour', 'literal MT roto "Client Bonjour"'),
    (r'Client\s+Olá', 'literal MT roto "Client Olá"'),
    (r'\bZacking\b', 'literal MT roto "Zacking"'),
    (r'\bTroublehooting\b', 'literal MT roto "Troublehooting"'),
    (r'页:1', 'literal MT roto "页:1"'),
]
BAD_VERSION_PATTERNS = [
    (r'(?<![\d.])16\.4\.4(?![\d.])', 'version corrupta 16.4.4 (esperado 16.0.4)'),
    (r'(?<![\d.])6\.2\.2(?![\d.])', 'version corrupta 6.2.2 (esperado 0.2.2)'),
    (r'v1\.1\.1\.1\.g', 'version corrupta v1.1.1.1.g'),
    (r'GoodbyeDPI\s+2\.2\.x', 'version corrupta GoodbyeDPI 2.2.x'),
    (r'GoodbyeDPI\s+2\.2\.2', 'version corrupta GoodbyeDPI 2.2.2'),
]
RESIDUAL_EXACT = [
    r'Comprobación',
    r'Cálculo\s+Criptográfico',
    r'Quad9\s+primario',
    r'Diagnóstico\s+de\s+salida',
    r'\bPrivacidad\b',
    r'\bConfiguración\b',
    r'\bEscenario\b',
    r'\bAdvertencia\b',
    r'Red\s+and\s+Internet',
    r'\badjustments\b',
    r'\bTambién\b',
    r'\bAdemás\b',
    r'\bSegún\b',
]
RESIDUAL_REGEX = re.compile(
    '|'.join([
        r'[ñÑ¿¡]',
        r'\b\w+ción\b',
        r'\b\w+ciones\b',
        r'\b(?:Primario|Secundario|Bloqueado|Permitido|Cifrado|Criptográfico|Señuelo|Pendiente)\b',
    ] + RESIDUAL_EXACT),
    re.IGNORECASE,
)
MERMAID_RESIDUAL_REGEX = re.compile(
    '|'.join([
        r'[ñÑ¿¡]',
        r'\b\w+ción\b',
        r'\b\w+ciones\b',
        r'\b(?:Comprobación|Cálculo|Criptográfico|Diagnóstico|Privacidad|Configuración|Escenario|Advertencia|Primario|Secundario|Bloqueado|Permitido|Consultas?|Respuestas?|Clientes?|Servidores?|Cifrado|Señuelo|Descarga|Salida|Entrada|Tráfico|Registro|Evento|Alerta|Ajustes|Listas?\s+[Nn]egras?)\b',
        r'Red\s+and\s+Internet',
        r'\badjustments\b',
    ]),
    re.IGNORECASE,
)

VERSION_TOKEN_RE = re.compile(r'(?<![\w.])v?\d+\.\d+\.(?:\d+|x)(?:\.\d+)?(?![\w.])')
NUMBER_TOKEN_RE = re.compile(r'(?<![\w.])(\d{2,5})(?![\w.])')
HEADING_RE = re.compile(r'^(#{1,6})\s+(.*)$')
FENCE_OPEN_RE = re.compile(r'^ {0,3}(`{3,}|~{3,})(.*)$')
LINK_TEXT_BAD_RE = re.compile(r'^(?:_+|-+|Home-|Home-from)$')


class Findings:
    def __init__(self):
        self.items = []

    def add(self, path, line, kind, message):
        self.items.append({'path': path, 'line': line, 'kind': kind, 'message': message})


def strip_blockquote(line):
    """Quita prefijos de cita '> ' (incluso anidados) al inicio de la linea."""
    probe = line
    while True:
        m = re.match(r'^\s{0,3}>\s?', probe)
        if not m:
            break
        probe = probe[m.end():]
    return probe


def parse_document(text):
    """Separa lineas fuera de cercas, bloques Mermaid y errores de cerca."""
    lines = text.replace('\r\n', '\n').replace('\r', '\n').split('\n')
    outside = []  # (lineno, raw_line, unquoted_line)
    mermaid = []  # (start_line, [lines])
    malformed_fences = []
    in_fence = False
    fence_char = ''
    fence_len = 0
    fence_start = 0
    fence_lang = ''
    fence_lines = []
    fence_quote = False
    for lineno, raw in enumerate(lines, 1):
        unquoted = strip_blockquote(raw)
        if not in_fence:
            m = FENCE_OPEN_RE.match(unquoted)
            if m:
                marker = m.group(1)
                in_fence = True
                fence_char = marker[0]
                fence_len = len(marker)
                fence_start = lineno
                fence_lang = m.group(2).strip().split()[0].lower() if m.group(2).strip() else ''
                fence_lines = []
                fence_quote = unquoted != raw
                continue
            outside.append((lineno, raw, unquoted))
        else:
            close_re = r'^ {0,3}' + re.escape(fence_char) + '{' + str(fence_len) + r',}\s*$'
            if re.match(close_re, unquoted):
                if fence_lang == 'mermaid':
                    mermaid.append((fence_start, fence_lines))
                in_fence = False
                fence_char = ''
                fence_len = 0
                fence_lang = ''
                fence_lines = []
                fence_quote = False
                continue
            if fence_lang == 'mermaid':
                fence_lines.append((lineno, strip_blockquote(raw) if fence_quote else raw))
    if in_fence:
        malformed_fences.append((fence_start, 'bloque cercado sin cerrar'))
        if fence_lang == 'mermaid':
            mermaid.append((fence_start, fence_lines))
    return outside, mermaid, malformed_fences


def is_http_or_special(dest):
    d = dest.strip().lower()
    return (
        not d
        or d.startswith('#')
        or d.startswith('//')
        or re.match(r'^[a-z][a-z0-9+.-]*:', d) is not None
    )


def mask_inline_code(text):
    """Devuelve (texto_enmascarado, spans, sin_cerrar). Las cercas se sustituyen por X."""
    out = []
    spans = []
    unclosed = False
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        if ch == '`':
            # Un backtick escapado no abre un code span.
            backslashes = 0
            k = i - 1
            while k >= 0 and text[k] == '\\':
                backslashes += 1
                k -= 1
            if backslashes % 2 == 1:
                out.append(ch)
                i += 1
                continue
            run = 1
            while i + run < n and text[i + run] == '`':
                run += 1
            marker = '`' * run
            j = i + run
            found = -1
            while j < n:
                idx = text.find(marker, j)
                if idx < 0:
                    break
                # Debe ser una secuencia exactamente de la misma longitud.
                before_ok = idx == 0 or text[idx - 1] != '`'
                after = idx + run
                after_ok = after >= n or text[after] != '`'
                if before_ok and after_ok:
                    found = idx
                    break
                j = idx + 1
            if found < 0:
                unclosed = True
                spans.append(text[i + run:])
                # Conserva el resto como texto enmascarado para no ocultar otros errores.
                out.append('X')
                i += run
                continue
            spans.append(text[i + run:found])
            out.append('X')
            i = found + run
        else:
            out.append(ch)
            i += 1
    return ''.join(out), spans, unclosed


def mask_urls(text):
    text = re.sub(r'https?://[^\s)>\]`*]+', 'URL', text)
    # Conserva un destino alfanumerico para que los parentesis de un enlace no
    # se confundan con parentesis vacios en prosa.
    text = re.sub(r'\]\([^)\n]*\)', '](URL)', text)
    return text


def strip_quote_and_list(line):
    s = strip_blockquote(line)
    s = re.sub(r'^\s*(?:[-*+]|\d+[.)])\s+', '', s)
    return s


def strip_task_checkbox(line):
    """Quita la marca de tarea '- [ ]' / '- [x]' valida al inicio de una linea."""
    s = strip_blockquote(line)
    return re.sub(r'^\s*(?:[-*+]|\d+[.)])\s+\[[ xX]\]\s*', '', s)


def is_selector_line(lineno, line, mode):
    """Detecta la barra selectora de idiomas (se permite enlaces al original es)."""
    if lineno > 25:
        return False
    links = find_links(line)
    md_links = [l for l in links if parse_dest(l[1]).lower().split('#')[0].split('?')[0].endswith('.md')]
    if len(md_links) >= 6:
        return True
    # Algunos selectores de Wiki usan una tabla o barra con 12 enlaces de idioma.
    if len(md_links) >= 4 and ('.md' in line):
        return True
    return False


def mask_residual_allowed(text):
    text = text.replace('Español', 'LANG').replace('Español', 'LANG')
    text = re.sub(r'\bEDICIONES-WINDOWS\b', 'DOC', text)
    return text


def is_table_delimiter(line):
    s = strip_blockquote(line).strip()
    if '|' not in s:
        return False
    masked, _, _ = mask_inline_code(s)
    cells = split_table_cells(masked)
    if len(cells) < 2:
        return False
    for c in cells:
        if not re.match(r'^:?-{1,}:?$', c.strip()):
            return False
    return True


def has_unescaped_pipe(line):
    masked, _, _ = mask_inline_code(strip_blockquote(line))
    masked = masked.replace('\\|', '')
    return '|' in masked


def split_table_cells(line):
    masked, _, _ = mask_inline_code(line)
    masked = masked.replace('\\|', '\x00')
    s = masked.strip()
    if s.startswith('|'):
        s = s[1:]
    if s.endswith('|'):
        s = s[:-1]
    return s.split('|')


def is_hr_line(line):
    s = strip_blockquote(line).strip()
    return bool(re.match(r'^(?:\*\s*){3,}$', s)) or bool(re.match(r'^(?:-\s*){3,}$', s)) or bool(re.match(r'^(?:_\s*){3,}$', s))


def find_links(line):
    """Encuentra enlaces e imagenes inline: devuelve (texto, destino, es_imagen, badge)."""
    found = []
    i = 0
    n = len(line)
    while i < n:
        if line[i] == '[':
            is_img = i > 0 and line[i - 1] == '!'
            # Busca el ']' balanceado.
            depth = 1
            j = i + 1
            while j < n and depth > 0:
                if line[j] == '\\':
                    j += 2
                    continue
                if line[j] == '[':
                    depth += 1
                elif line[j] == ']':
                    depth -= 1
                j += 1
            if depth == 0 and j < n and line[j] == '(':
                # Paréntesis de destino balanceados.
                pdepth = 1
                k = j + 1
                while k < n and pdepth > 0:
                    if line[k] == '\\':
                        k += 2
                        continue
                    if line[k] == '(':
                        pdepth += 1
                    elif line[k] == ')':
                        pdepth -= 1
                    k += 1
                if pdepth == 0:
                    text = line[i + 1:j - 1]
                    dest_raw = line[j + 1:k - 1].strip()
                    badge = text.lstrip().startswith('![')
                    found.append((text, dest_raw, is_img, badge, i))
                    i = k
                    continue
        i += 1
    return found


def parse_dest(dest_raw):
    raw = dest_raw.strip()
    if not raw:
        return ''
    if raw.startswith('<'):
        end = raw.find('>')
        if end > 0:
            return raw[1:end].strip()
    # Quita un titulo opcional entre comillas tras el destino.
    m = re.match(r'^(\S+)(?:\s+(?:"[^"]*"|\'[^\']*\'|\([^)]*\)))?$', raw)
    if m:
        return m.group(1).strip('<>')
    # Destino con espacios sin escapar: se conserva completo para detectar el problema.
    return raw.strip('<>')


def local_target_path(file_path, dest):
    d = unquote(parse_dest(dest))
    d = d.split('#', 1)[0].split('?', 1)[0]
    if not d or is_http_or_special(d):
        return None
    d = d.replace('\\', '/')
    if d.startswith('/'):
        return Path(d.lstrip('/'))
    return (file_path.parent / d)


def lang_siblings_info(path, mode, root):
    """Devuelve (lang, base_path) si el fichero es una traduccion, si no (None, None)."""
    name = path.name
    m = (REPO_LANG_RE if mode == 'repo' else WIKI_LANG_RE).match(name)
    if not m:
        return None, None
    lang = m.group('lang')
    base = m.group('base')
    base_path = path.parent / (base + '.md')
    return lang, base_path


def scan_file(path, root, mode, findings, verbose=False):
    rel = path.relative_to(root).as_posix()
    try:
        raw_text = path.read_text(encoding='utf-8-sig')
    except UnicodeDecodeError as exc:
        findings.add(rel, 1, 'encoding', 'no es UTF-8 valido: %s' % exc)
        return
    text = raw_text.replace('\r\n', '\n').replace('\r', '\n')
    outside, mermaid, malformed_fences = parse_document(text)
    for line, msg in malformed_fences:
        findings.add(rel, line, 'cerca', msg)

    lang, base_path = lang_siblings_info(path, mode, root)
    is_translation = lang is not None

    # --- Tokens y literales prohibidos en cualquier parte del fichero ---
    for lineno, line in enumerate(text.split('\n'), 1):
        for rx, msg in [(PLACEHOLDER_RE, 'placeholder de traduccion residual')]:
            if rx.search(line):
                findings.add(rel, lineno, 'placeholder', msg)
        for pattern, msg in MT_BROKEN_PATTERNS:
            if re.search(pattern, line):
                findings.add(rel, lineno, 'mt', msg)
        for pattern, msg in BAD_VERSION_PATTERNS:
            if re.search(pattern, line):
                findings.add(rel, lineno, 'version', msg)

    # --- Lineas individuales: enlaces, tablas, corchetes, parentesis ---
    lines_list = text.split('\n')
    # Tablas (se procesan sobre las lineas fuera de cercas)
    outside_by_line = {ln: unq for ln, raw, unq in outside}
    i = 1
    n_lines = len(lines_list)
    while i <= n_lines:
        if i in outside_by_line and i + 1 in outside_by_line:
            cur = outside_by_line[i]
            nxt = outside_by_line[i + 1]
            if has_unescaped_pipe(cur) and is_table_delimiter(nxt) and not HEADING_RE.match(cur.strip()):
                header_count = len(split_table_cells(strip_blockquote(cur)))
                delim_count = len(split_table_cells(strip_blockquote(nxt)))
                if header_count != delim_count:
                    findings.add(rel, i, 'tabla', 'cabecera con %d columnas y separador con %d' % (header_count, delim_count))
                j = i + 2
                expected = header_count
                while j <= n_lines and j in outside_by_line:
                    row = outside_by_line[j]
                    if not row.strip():
                        break
                    if HEADING_RE.match(row.strip()) or not has_unescaped_pipe(row):
                        break
                    # No considerar una nueva cabecera de tabla como fila.
                    if j + 1 in outside_by_line and is_table_delimiter(outside_by_line[j + 1]) and has_unescaped_pipe(row):
                        break
                    count = len(split_table_cells(strip_blockquote(row)))
                    if count != expected:
                        findings.add(rel, j, 'tabla', 'fila con %d columnas; se esperaban %d' % (count, expected))
                    j += 1
                i = j
                continue
        i += 1

    for lineno, raw, unq in outside:
        line = unq
        stripped = line.strip()
        if not stripped:
            continue
        is_hr = is_hr_line(line)
        heading = HEADING_RE.match(stripped)
        # Enlaces e imagenes: se revisan tambien en cabeceras y tablas.
        if not is_hr:
            for ltext, dest_raw, is_img, badge, _pos in find_links(line):
                dest = parse_dest(dest_raw)
                if not is_img and not badge:
                    t = ltext.strip()
                    if not t:
                        findings.add(rel, lineno, 'enlace', 'enlace con texto vacio: [](%s)' % dest_raw)
                    elif LINK_TEXT_BAD_RE.match(t) or t in ('Home-', 'Home-from'):
                        findings.add(rel, lineno, 'enlace', 'enlace con texto placeholder "%s": [%s](%s)' % (t, ltext, dest_raw))
                if not dest_raw.strip() or dest == '':
                    if not badge:
                        findings.add(rel, lineno, 'enlace', 'enlace con destino vacio: [%s]()' % ltext)
                    continue
                if is_http_or_special(dest):
                    continue
                target = local_target_path(path, dest)
                if target is None:
                    continue
                # 404 a variantes .es.md inexistentes
                if target.name.endswith('.es.md'):
                    if not target.exists() and not (root / target.name).exists():
                        findings.add(rel, lineno, 'enlace404', 'enlace 404 a variante .es.md inexistente: %s' % dest_raw)
                # Traducciones que apuntan al original espanol existiendo variante en su idioma
                if is_translation and lineno > 20 and target.suffix.lower() == '.md' and not is_selector_line(lineno, line, mode):
                    try:
                        target_resolved = target.resolve()
                    except OSError:
                        target_resolved = target
                    name = target.name
                    if mode == 'repo':
                        m_es = re.match(r'^(.*)\.es\.md$', name)
                        if m_es:
                            stem = m_es.group(1)
                        elif REPO_LANG_RE.match(name):
                            stem = None
                        else:
                            stem = name[:-3]
                        if stem is not None:
                            sibling = target.parent / (stem + '.' + lang + '.md')
                            if sibling.exists() and sibling.resolve() != path.resolve():
                                findings.add(rel, lineno, 'enlace-idioma', 'enlace a Markdown en espanol existiendo %s: [%s](%s)' % (sibling.name, ltext, dest_raw))
                    else:
                        m_es = re.match(r'^(.*)-es\.md$', name)
                        if m_es:
                            stem = m_es.group(1)
                        elif WIKI_LANG_RE.match(name):
                            stem = None
                        else:
                            stem = name[:-3] if name.endswith('.md') else None
                        if stem is not None:
                            sibling = target.parent / (stem + '-' + lang + '.md')
                            if sibling.exists() and sibling.resolve() != path.resolve():
                                findings.add(rel, lineno, 'enlace-idioma', 'enlace a Markdown en espanol existiendo %s: [%s](%s)' % (sibling.name, ltext, dest_raw))

        if is_hr or heading and False:
            pass
        # Corchetes vacios y parentesis rotos (fuera de codigo inline, URLs y badges).
        masked_line, _spans, _ = mask_inline_code(strip_quote_and_list(line))
        masked_line = mask_urls(masked_line)
        # Excluye badges [![...](...)](...)
        masked_line = re.sub(r'\[!\[[^\]]*\]\([^)]*\)\]\([^)]*\)', 'BADGE', masked_line)
        # Corchetes vacios [ ] / [] que no formen parte de checkboxes validos.
        cb_line, _, _ = mask_inline_code(strip_task_checkbox(line))
        cb_line = mask_urls(cb_line)
        cb_line = re.sub(r'\[!\[[^\]]*\]\([^)]*\)\]\([^)]*\)', 'BADGE', cb_line)
        if re.search(r'\[\s*\]', cb_line):
            findings.add(rel, lineno, 'corchetes', 'corchetes vacios en prosa: [ ]')
        for m in re.finditer(r'\(([^()]*)\)', masked_line):
            inner = m.group(1)
            if re.fullmatch(r'\s*', inner):
                before = masked_line[:m.start()].rstrip()
                # Llamadas validas Func()
                if before and re.search(r'[A-Za-z_][A-Za-z0-9_.]*$', before):
                    continue
                findings.add(rel, lineno, 'parentesis', 'parentesis vacios en prosa: ()')
            elif re.fullmatch(r'[\s,;:./\\-]+', inner):
                findings.add(rel, lineno, 'parentesis', 'parentesis con solo puntuacion en prosa: (%s)' % inner)

    # --- Sintaxis inline por bloques/parrafos ---
    # Un parrafo puede abarcar varias lineas (negritas partidas por salto de
    # linea), pero cada elemento de lista, cabecera, fila de tabla o HR empieza
    # un bloque nuevo para no emparejar marcas entre elementos distintos.
    blocks = []
    current = []
    current_start = None
    current_kind = None
    list_start_re = re.compile(r'^\s{0,3}(?:[-*+]|\d+[.)])\s+')
    for lineno, raw, unq in outside:
        stripped = unq.strip()
        if not stripped:
            if current:
                blocks.append((current_start, current))
                current = []
                current_start = None
                current_kind = None
            continue
        is_hr = is_hr_line(unq)
        is_heading = bool(HEADING_RE.match(stripped))
        is_table_row = has_unescaped_pipe(unq)
        is_list = bool(list_start_re.match(unq)) and not is_table_row
        is_quote = raw.lstrip().startswith('>')
        is_single = is_hr or is_heading or is_table_row
        kind = 'single' if is_single else ('quote' if is_quote else ('list' if is_list else 'text'))
        start_new = False
        if not current:
            start_new = True
        elif is_single or current_kind == 'single':
            start_new = True
        elif kind == 'list':
            start_new = True
        elif kind == 'quote' and current_kind != 'quote':
            start_new = True
        elif kind == 'text' and current_kind == 'quote' and not raw[:1].isspace():
            start_new = True
        if start_new:
            if current:
                blocks.append((current_start, current))
            current = [(lineno, unq)]
            current_start = lineno
            current_kind = kind
        else:
            current.append((lineno, unq))
    if current:
        blocks.append((current_start, current))

    for start_line, block in blocks:
        block_text = '\n'.join(t for _, t in block)
        first_line = block[0][0]
        if is_hr_line(block_text.split('\n')[0]) and len(block) == 1:
            continue
        masked, spans, unclosed = mask_inline_code(block_text)
        if unclosed:
            findings.add(rel, first_line, 'backticks', 'comillas invertidas sin cerrar en bloque/parrafo')
        # El enfasis se analiza por parrafo/elemento de lista completo.
        task_text = '\n'.join(strip_task_checkbox(t) for _, t in block)
        masked_block, _, _ = mask_inline_code(task_text)
        masked_bold = mask_urls(masked_block)
        # Cuatro o mas asteriscos seguidos.
        for m in re.finditer(r'\*{4,}', masked_bold):
            findings.add(rel, first_line, 'bold', 'cuatro o mas asteriscos seguidos: %s' % m.group(0))
        # Asteriscos dobles impares.
        runs = re.findall(r'\*{2,}', masked_bold)
        marker_count = sum(len(r) // 2 for r in runs)
        if marker_count % 2 == 1:
            findings.add(rel, first_line, 'bold', 'marcadores ** impares en bloque/parrafo')
        # Negritas vacias, solo puntuacion o con espacios interiores.
        for m in re.finditer(r'\*\*([^*]+?)\*\*', masked_bold):
            inner = m.group(1)
            if inner[:1].isspace() or inner[-1:].isspace():
                findings.add(rel, first_line, 'bold', 'espacios indebidos dentro de **: **%s**' % inner[:40])
            content = inner.strip()
            if not content or not re.search(r'[^\W_]', content, re.UNICODE):
                findings.add(rel, first_line, 'bold', 'negrita vacia o solo con puntuacion: **%s**' % inner[:40])

    # --- Comparaciones con el original espanol ---
    if is_translation and base_path and base_path.exists():
        base_text = base_path.read_text(encoding='utf-8-sig').replace('\r\n', '\n').replace('\r', '\n')
        base_outside, base_mermaid, _ = parse_document(base_text)
        # Encabezados H1/H2
        def count_headings(outside_lines):
            h1 = h2 = 0
            for _ln, _raw, unq in outside_lines:
                m = HEADING_RE.match(unq.strip())
                if m:
                    if len(m.group(1)) == 1:
                        h1 += 1
                    elif len(m.group(1)) == 2:
                        h2 += 1
            return h1, h2
        bh1, bh2 = count_headings(base_outside)
        th1, th2 = count_headings(outside)
        if th1 < bh1:
            findings.add(rel, 1, 'estructura', 'faltan encabezados H1: %d frente a %d en espanol' % (th1, bh1))
        if th2 != bh2:
            findings.add(rel, 1, 'estructura', 'numero de encabezados H2 distinto al espanol: %d frente a %d' % (th2, bh2))
        # Bloques de codigo inline
        base_joined = '\n'.join(unq for _ln, _raw, unq in base_outside)
        trans_joined = '\n'.join(unq for _ln, _raw, unq in outside)
        _, base_spans, _ = mask_inline_code(base_joined)
        _, trans_spans, _ = mask_inline_code(trans_joined)
        if base_spans and len(trans_spans) < int(len(base_spans) * 0.8 + 0.999):
            findings.add(rel, 1, 'codigo', 'perdida de code spans: %d frente a %d en espanol (>20%%)' % (len(trans_spans), len(base_spans)))
        # Versiones y puertos/numeros criticos
        base_versions = set(VERSION_TOKEN_RE.findall(base_text))
        trans_versions = set(VERSION_TOKEN_RE.findall(text))
        missing_versions = sorted(base_versions - trans_versions)
        if missing_versions:
            findings.add(rel, 1, 'version', 'faltan versiones del original espanol: %s' % ', '.join(missing_versions))
        # Puertos: numeros en code spans, :puerto y 'puerto N' del original.
        _, base_spans_all, _ = mask_inline_code(base_text)
        ports = set()
        for sp in base_spans_all:
            t = sp.strip()
            if re.fullmatch(r'\d{2,5}', t):
                ports.add(t)
        for m in re.finditer(r':(\d{2,5})\b', base_text):
            ports.add(m.group(1))
        for m in re.finditer(r'\b(?:puerto|port|porta)\s+(\d{2,5})\b', base_text, re.I):
            ports.add(m.group(1))
        trans_numbers = set(NUMBER_TOKEN_RE.findall(text))
        # Tambien acepta si el puerto aparece pegado a ':' o dentro de code span.
        missing_numbers = sorted(p for p in ports if p not in trans_numbers)
        if missing_numbers:
            findings.add(rel, 1, 'puerto', 'faltan numeros/puertos del original espanol: %s' % ', '.join(missing_numbers[:15]))

    # --- Contenido Mermaid y prosa en idiomas no espanoles ---
    if is_translation:
        for start_line, mlines in mermaid:
            for lineno, mline in mlines:
                m = MERMAID_RESIDUAL_REGEX.search(mline)
                if m:
                    findings.add(rel, lineno, 'mermaid-es', 'texto espanol residual en Mermaid: %s' % m.group(0))
        # Prosa (sin cercas, sin codigo inline, sin URLs)
        prose_parts = []
        for lineno, raw, unq in outside:
            masked, _, _ = mask_inline_code(unq)
            masked = mask_urls(masked)
            prose_parts.append((lineno, masked))
        for lineno, pline in prose_parts:
            raw_line = lines_list[lineno - 1] if lineno - 1 < len(lines_list) else ''
            if is_selector_line(lineno, raw_line, mode):
                continue
            # Se permite el endonimo Espanol y el nombre de fichero EDICIONES-WINDOWS.
            probe = mask_residual_allowed(pline)
            m = RESIDUAL_REGEX.search(probe)
            if m:
                findings.add(rel, lineno, 'residual-es', 'texto espanol residual en prosa: %s' % m.group(0))

    if verbose:
        print('REVISADO: %s' % rel)


def main(argv=None):
    parser = argparse.ArgumentParser(description='Validador de calidad Markdown para The Fortress')
    parser.add_argument('--root', default=None, help='Directorio raiz a escanear')
    parser.add_argument('--mode', choices=('repo', 'wiki'), default='repo', help='Tipo de arbol Markdown')
    parser.add_argument('--verbose', action='store_true', help='Muestra cada fichero revisado')
    args = parser.parse_args(argv)

    default_root = Path(__file__).resolve().parent.parent
    if args.mode == 'wiki' and not args.root:
        print('ERROR: --mode wiki requiere --root <ruta_wiki>.', file=sys.stderr)
        return 2
    root = Path(args.root).resolve() if args.root else default_root
    if not root.is_dir():
        print('ERROR: no existe el directorio %s' % root, file=sys.stderr)
        return 2

    md_files = []
    for p in sorted(root.rglob('*.md')):
        rel_parts = p.relative_to(root).parts
        if any(part in SKIP_DIRS for part in rel_parts):
            continue
        md_files.append(p)

    findings = Findings()
    for p in md_files:
        scan_file(p, root, args.mode, findings, verbose=args.verbose)

    if findings.items:
        by_file = collections.defaultdict(list)
        for item in findings.items:
            by_file[item['path']].append(item)
        for path in sorted(by_file):
            for item in sorted(by_file[path], key=lambda x: (x['line'], x['kind'], x['message'])):
                print('%s:%d: [%s] %s' % (path, item['line'], item['kind'], item['message']))
        print('FALLO: %d error(es) en %d ficheros de %d Markdown (modo %s).' % (
            len(findings.items), len(by_file), len(md_files), args.mode))
        return 1

    print('OK: %d ficheros Markdown validados sin errores (modo %s).' % (len(md_files), args.mode))
    return 0


if __name__ == '__main__':
    sys.exit(main())
