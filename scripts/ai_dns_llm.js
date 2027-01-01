'use strict';
/*
 * IA-LLM: cliente HTTP loopback hacia Fortress XDR (127.0.0.1:18443) y rechazo
 * fail-closed de cualquier URL no loopback. Sin dependencias npm.
 */
const fs = require('fs');
const http = require('http');
const path = require('path');

const LOOPBACK_HOSTS = new Set(['127.0.0.1', '::1', 'localhost', '[::1]']);
const DEFAULT_XDR_URL = 'http://127.0.0.1:18443';
const DEFAULT_TOKEN_PATH = process.env.FORTRESS_XDR_TOKEN || 'C:\\FortressXDR\\config\\api.token';

function isLoopbackHost(hostname) {
  return LOOPBACK_HOSTS.has(String(hostname || '').trim().toLowerCase());
}

function validateLoopbackUrl(rawUrl) {
  let u;
  try {
    u = new URL(rawUrl);
  } catch (e) {
    throw new Error('URL invalida');
  }
  if (u.protocol !== 'http:' && u.protocol !== 'https:') throw new Error('protocolo no permitido');
  if (!isLoopbackHost(u.hostname)) throw new Error('URL no loopback rechazada: ' + u.hostname);
  return u;
}

function readToken(tokenPath = DEFAULT_TOKEN_PATH) {
  try {
    const t = fs.readFileSync(tokenPath, 'utf8').trim();
    return t.length >= 32 ? t : '';
  } catch (e) {
    return '';
  }
}

function postJson(rawUrl, bodyObj, headers = {}, timeoutMs = 4000) {
  return new Promise((resolve, reject) => {
    let u;
    try {
      u = validateLoopbackUrl(rawUrl);
    } catch (e) {
      reject(e);
      return;
    }
    const payload = JSON.stringify(bodyObj || {});
    const req = http.request({
      hostname: u.hostname,
      port: u.port || 80,
      path: u.pathname + u.search,
      method: 'POST',
      headers: Object.assign({
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(payload),
      }, headers || {}),
    }, (res) => {
      let data = '';
      res.on('data', (c) => { data += c; });
      res.on('end', () => {
        let parsed = null;
        try { parsed = JSON.parse(data || '{}'); } catch (e) { parsed = null; }
        resolve({ statusCode: res.statusCode, json: parsed, raw: data });
      });
      res.on('error', reject);
    });
    req.setTimeout(timeoutMs, () => req.destroy(new Error('timeout')));
    req.on('error', reject);
    req.write(payload);
    req.end();
  });
}

// Consulta el daemon XDR loopback. Devuelve null si no esta disponible (el
// llamador debe degradar a JS local sin bloquear el DNS).
async function analyzeDomainViaXdr(domain, opts = {}) {
  const baseUrl = opts.baseUrl || process.env.FORTRESS_XDR_URL || DEFAULT_XDR_URL;
  const token = opts.token || readToken(opts.tokenPath || DEFAULT_TOKEN_PATH);
  if (!token) return { ok: false, error: 'sin_token', verdict: null };
  let url;
  try {
    url = validateLoopbackUrl(String(baseUrl).replace(/\/$/, '') + '/v1/analyze/dns');
  } catch (e) {
    return { ok: false, error: 'url_no_loopback', verdict: null };
  }
  try {
    const payload = {
      domain: String(domain || ''),
      source: opts.source || 'ai_dns_guard',
      pid: opts.pid || null,
      qtype: opts.qtype || null,
      status: opts.status || null,
      answers: opts.answers || null,
      beacon: opts.beacon || null,
      local_features: opts.local_features || null,
    };
    const res = await postJson(url.toString(), payload, { Authorization: 'Bearer ' + token }, Number(opts.timeoutMs || 4000));
    if (res.statusCode !== 200 || !res.json) {
      return { ok: false, error: 'http_' + res.statusCode, verdict: null };
    }
    const j = res.json;
    const verdict = j.verdict_cpu === 'malicious' ? 'MALICIOUS'
      : (j.verdict_cpu === 'suspicious' ? 'SUSPICIOUS' : 'SAFE');
    return {
      ok: true,
      verdict,
      score_cpu: j.score_cpu,
      llm: j.llm || null,
      domain_hash: j.domain_hash || null,
    };
  } catch (e) {
    return { ok: false, error: e.message || 'error_red', verdict: null };
  }
}

// Cliente directo loopback a llama-server/Ollama (opcional).
async function askDirectLoopback(rawUrl, bodyObj, timeoutMs = 8000) {
  const res = await postJson(rawUrl, bodyObj, {}, timeoutMs);
  return res;
}

module.exports = {
  LOOPBACK_HOSTS,
  DEFAULT_XDR_URL,
  DEFAULT_TOKEN_PATH,
  isLoopbackHost,
  validateLoopbackUrl,
  readToken,
  postJson,
  analyzeDomainViaXdr,
  askDirectLoopback,
};
