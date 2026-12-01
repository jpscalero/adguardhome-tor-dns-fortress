#!/usr/bin/env node
'use strict';

/*
 * Validador de diagramas Mermaid sin dependencias externas.
 * Comprueba encabezado, balance de bloques y etiquetas de arista |...|
 * para evitar regresiones como [//onion//] en GitHub Markdown.
 */

const fs = require('fs');
const path = require('path');

const VALID_HEADER_RE = /^(flowchart|graph|sequenceDiagram|stateDiagram-v2|stateDiagram|classDiagram|erDiagram|xychart-beta)\b/;
const SKIP_DIRS = new Set(['.git', 'node_modules', '.system_generated']);

function validateMermaidBlock(code) {
  const issues = [];
  const rawLines = String(code || '').split(/\r?\n/);

  let diagramType = '';
  for (const raw of rawLines) {
    const trimmed = raw.trim();
    if (!trimmed || trimmed.startsWith('%%')) continue;
    if (!VALID_HEADER_RE.test(trimmed)) {
      issues.push(`Encabezado Mermaid invalido o desconocido: "${trimmed}"`);
      return issues;
    }
    diagramType = trimmed.match(VALID_HEADER_RE)[1];
    break;
  }

  if (!diagramType) {
    issues.push('Bloque Mermaid vacio');
    return issues;
  }

  let depth = 0;
  for (let i = 0; i < rawLines.length; i++) {
    const lineNo = i + 1;
    const trimmed = rawLines[i].trim();
    if (!trimmed || trimmed.startsWith('%%')) continue;

    if (diagramType === 'flowchart' || diagramType === 'graph') {
      if (/^subgraph\b/.test(trimmed)) depth++;
      else if (/^end\s*$/.test(trimmed)) depth--;
    } else if (diagramType === 'sequenceDiagram') {
      if (/^(alt|loop|opt|par|rect|critical)\b/.test(trimmed)) depth++;
      else if (/^end\s*$/.test(trimmed)) depth--;
    }

    if (depth < 0) {
      issues.push(`Linea ${lineNo}: cierre 'end' sin bloque abierto`);
      depth = 0;
    }

    // Etiquetas de arista |...| sin comillas dobles no deben contener corchetes/llaves ni [/ o [\
    if (diagramType === 'flowchart' || diagramType === 'graph') {
      const edgeRe = /\|([^|\r\n]+)\|/g;
      let match;
      while ((match = edgeRe.exec(rawLines[i])) !== null) {
        const lbl = match[1].trim();
        if (lbl.startsWith('"') && lbl.endsWith('"')) continue;
        if (/[\[\]{}]|\[\/|\[\\/.test(lbl)) {
          issues.push(`Linea ${lineNo}: etiqueta de arista sin comillas con delimitadores conflictivos: |${match[1]}|`);
        }
      }
    }
  }

  if (depth !== 0) {
    issues.push(`Bloques abiertos sin cerrar (balance final=${depth})`);
  }

  return issues;
}

function collectMarkdownFiles(dir, out = []) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (SKIP_DIRS.has(entry.name)) continue;
    const fullPath = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      collectMarkdownFiles(fullPath, out);
    } else if (entry.isFile() && entry.name.toLowerCase().endsWith('.md')) {
      out.push(fullPath);
    }
  }
  return out;
}

function scanMarkdownFiles(rootDir) {
  const files = collectMarkdownFiles(rootDir);
  const failures = [];
  let blockCount = 0;
  const blockRe = /```mermaid\r?\n([\s\S]*?)```/g;

  for (const filePath of files) {
    const content = fs.readFileSync(filePath, 'utf8');
    let match;
    let idx = 0;
    blockRe.lastIndex = 0;
    while ((match = blockRe.exec(content)) !== null) {
      idx++;
      blockCount++;
      const issues = validateMermaidBlock(match[1]);
      if (issues.length > 0) {
        failures.push({
          file: path.relative(rootDir, filePath),
          blockIndex: idx,
          issues
        });
      }
    }
  }

  return { fileCount: files.length, blockCount, failures };
}

if (require.main === module) {
  const rootDir = path.resolve(__dirname, '..');
  const report = scanMarkdownFiles(rootDir);
  if (report.failures.length > 0) {
    for (const f of report.failures) {
      console.error(`ERROR Mermaid en ${f.file} (bloque #${f.blockIndex}): ${f.issues.join('; ')}`);
    }
    process.exit(1);
  }
  console.log(`OK: ${report.blockCount} diagramas Mermaid validados en ${report.fileCount} ficheros Markdown.`);
}

module.exports = {
  validateMermaidBlock,
  scanMarkdownFiles
};
