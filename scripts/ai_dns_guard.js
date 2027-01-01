// ==============================================================================
// 🛡️ AI DNS Centinela v2.2 — Gemini Flash Lite + DGA + C2 Beaconing
// ==============================================================================
// Proactive AI sentinel that monitors AdGuard Home query logs in real-time.
// Detects algorithmically-generated domains (DGA) via Shannon entropy and
// periodic C2 beaconing via standard deviation heuristics.
// Suspicious domains are confirmed by Gemini AI before blocking.
// Includes anti-false-positive cloud filters, .onion exclusion, and memory pruning.
// ==============================================================================

const { execFileSync } = require('child_process');
const crypto = require('crypto');
const fs = require('fs');
const http = require('http');
const https = require('https');
const net = require('net');
const path = require('path');
const tls = require('tls');
// B13 (Fase 4b): el filtro Decoy comparte la fuente real del pool con decoy_dns.js.
const { isKnownDecoyBase } = require('./decoy_dns.js');
// Fase 6 (XDR v4): pre-filtro JS local, linea base, feedback y cliente loopback.
const aiFeatures = require('./ai_dns_features.js');
const aiBaseline = require('./ai_dns_baseline.js');
const aiFeedback = require('./ai_dns_feedback.js');
const aiLlm = require('./ai_dns_llm.js');

// Portable paths — detect flat deployment (C:\AdGuardHome) vs repository (scripts/)
const IS_DEPLOYED = fs.existsSync(path.join(__dirname, 'AdGuardHome.exe')) ||
  fs.existsSync(path.join(__dirname, 'AdGuardHome.yaml'));
const BASE_DIR = process.env.FORTRESS_DIR || (IS_DEPLOYED ? __dirname : path.resolve(__dirname, '..'));
const ENV_PATH = process.env.ENV_FILE || path.join(BASE_DIR, 'config', '.env');
const CACHE_PATH = process.env.CACHE_FILE || path.join(BASE_DIR, 'data', 'checked_domains.json');
const QUARANTINE_PATH = process.env.AI_QUARANTINE_FILE || path.join(BASE_DIR, 'data', 'ai_quarantine.json');
const LOG_PATH = process.env.AI_GUARD_LOG || path.join(BASE_DIR, 'logs', 'ai_guard.log');

// ─── Load .env (before deriving connection & scan parameters) ───────────────
let env = {};
const envPaths = [
  ENV_PATH,
  path.join(BASE_DIR, '.env'),
  path.join(__dirname, '..', 'config', '.env'),
  path.join(__dirname, '..', '.env')
];
if (IS_DEPLOYED || BASE_DIR.toLowerCase() === 'c:\\adguardhome') {
  envPaths.push('C:\\AdGuardHome\\config\\.env', 'C:\\AdGuardHome\\.env');
}
for (const ep of envPaths) {
  try {
    if (ep && fs.existsSync(ep)) {
      const lines = fs.readFileSync(ep, 'utf8').split(/\r?\n/);
      for (const l of lines) {
        const trimmed = l.trim();
        if (!trimmed || trimmed.startsWith('#') || trimmed.startsWith(';')) continue;
        const m = trimmed.match(/^([A-Za-z0-9_]+)=(.*)$/);
        if (m) {
          const val = m[2].trim().replace(/^["']|["']$/g, '');
          env[m[1].trim()] = val;
        }
      }
      break;
    }
  } catch (e) { /* try next candidate */ }
}

// AdGuard Home connection defaults (matches AdGuardHome.template.yaml 127.0.0.1:3000)
const AGH_HOST = process.env.AGH_HOST || env.AGH_HOST || '127.0.0.1';
const AGH_PORT = parseInt(process.env.AGH_PORT || env.AGH_PORT || '3000', 10);

// Scan configuration
const SCAN_INTERVAL_MS = parseInt(process.env.SCAN_INTERVAL || env.SCAN_INTERVAL || '50000', 10);
const QUERY_LIMIT = parseInt(process.env.QUERY_LIMIT || env.QUERY_LIMIT || '200', 10);
const AI_RATE_DELAY_MS = 1200; // Delay between Gemini API calls to respect rate limits

// Ensure directories exist
function ensureDir(filePath) {
  const dir = path.dirname(filePath);
  if (!fs.existsSync(dir)) {
    fs.mkdirSync(dir, { recursive: true });
  }
}

// Escritura atomica con temp unico + fsync + rename. En Windows, si rename
// falla (antivirus, handle abierto), usa respaldo + copia verificada + rollback.
// Los errores siempre se propagan: quien llama decide y no se ocultan fallos.
function writeFileAtomic(filePath, data) {
  ensureDir(filePath);
  const dir = path.dirname(filePath);
  const base = path.basename(filePath);
  let tmp = path.join(dir, base + '.' + process.pid + '.' + crypto.randomBytes(6).toString('hex') + '.tmp');
  let fd = null;
  try {
    fd = fs.openSync(tmp, 'wx', 0o600);
    fs.writeFileSync(fd, data, 'utf8');
    try { fs.fsyncSync(fd); } catch (fsyncErr) { /* algunos FS no soportan fsync */ }
    fs.closeSync(fd);
    fd = null;
    try {
      fs.renameSync(tmp, filePath);
      tmp = null;
      return;
    } catch (renameErr) {
      if (process.platform !== 'win32') throw renameErr;
      const backup = path.join(dir, base + '.bak.' + process.pid + '.' + Date.now());
      let hadExisting = false;
      if (fs.existsSync(filePath)) {
        fs.copyFileSync(filePath, backup);
        hadExisting = true;
      }
      try {
        fs.copyFileSync(tmp, filePath);
        const verify = fs.readFileSync(filePath, 'utf8');
        if (verify !== data) throw new Error('verificacion de escritura atomica fallida');
        try {
          const checkFd = fs.openSync(filePath, 'r+');
          try { fs.fsyncSync(checkFd); } catch (fsyncErr) { /* opcional */ }
          fs.closeSync(checkFd);
        } catch (syncErr) { /* la verificacion de contenido ya paso */ }
        try { fs.unlinkSync(tmp); } catch (unlinkErr) { /* se limpia en finally */ }
        tmp = null;
        if (hadExisting) { try { fs.unlinkSync(backup); } catch (unlinkErr) { /* temporal */ } }
        return;
      } catch (fallbackErr) {
        try {
          if (hadExisting) fs.copyFileSync(backup, filePath);
          else if (fs.existsSync(filePath)) fs.unlinkSync(filePath);
        } catch (rollbackErr) { /* se informa el error original */ }
        try { fs.unlinkSync(backup); } catch (unlinkErr) { /* temporal */ }
        throw fallbackErr;
      }
    }
  } finally {
    if (fd !== null) { try { fs.closeSync(fd); } catch (closeErr) { /* ignorar */ } }
    if (tmp && fs.existsSync(tmp)) { try { fs.unlinkSync(tmp); } catch (unlinkErr) { /* ignorar */ } }
  }
}

function log(msg) {
  const line = `[${new Date().toISOString()}] ${msg}\n`;
  process.stdout.write(line);
  try {
    ensureDir(LOG_PATH);
    fs.appendFileSync(LOG_PATH, line, 'utf8');
    // Rotate log if > 2MB
    const stat = fs.statSync(LOG_PATH);
    if (stat.size > 2 * 1024 * 1024) {
      const oldLog = LOG_PATH + '.old';
      if (fs.existsSync(oldLog)) fs.unlinkSync(oldLog);
      fs.renameSync(LOG_PATH, oldLog);
    }
  } catch (e) { /* silent */ }
}

let dpapiResolutionFailed = false;
function resolveEnvSecret(rawVal) {
  if (!rawVal || typeof rawVal !== 'string') return '';
  if (!rawVal.startsWith('DPAPI:')) return rawVal;
  if (process.platform !== 'win32') {
    dpapiResolutionFailed = true;
    log('ERROR [DPAPI_RESOLVE_FAILED]: secreto DPAPI en .env sin Windows para descifrarlo.');
    return '';
  }
  const payload = rawVal.slice(6).trim();
  if (!payload) {
    dpapiResolutionFailed = true;
    log('ERROR [DPAPI_RESOLVE_FAILED]: secreto DPAPI vacio o corrupto en .env.');
    return '';
  }
  try {
    const psScript = [
      'Add-Type -AssemblyName System.Security;',
      '$b=[Convert]::FromBase64String($env:FORTRESS_DPAPI_B64);',
      "$e=[Text.Encoding]::ASCII.GetBytes('AdGuardHome-Fortress-DPAPI-v1');",
      '[Text.Encoding]::UTF8.GetString([Security.Cryptography.ProtectedData]::Unprotect($b,$e,[Security.Cryptography.DataProtectionScope]::LocalMachine))'
    ].join(' ');
    return execFileSync('powershell.exe', ['-NoProfile', '-NonInteractive', '-Command', psScript], {
      env: { ...process.env, FORTRESS_DPAPI_B64: payload },
      encoding: 'utf8',
      timeout: 5000,
      windowsHide: true
    }).replace(/[\r\n]+$/, '');
  } catch (e) {
    dpapiResolutionFailed = true;
    log('ERROR [DPAPI_RESOLVE_FAILED]: no se pudo descifrar un secreto DPAPI en .env (ejecuta como el usuario/maquina que lo cifro).');
    return '';
  }
}

function isPlaceholderSecret(val) {
  if (!val) return true;
  const trimmed = String(val).trim();
  if (!trimmed) return true;
  return /^(cambia_esto|your_.*|change_.*|placeholder|changeme|tu_contrasena|__.*__)$/i.test(trimmed);
}

const AGH_USER = env.ADGUARD_USERNAME || process.env.ADGUARD_USERNAME || 'admin';
const AGH_PASS = resolveEnvSecret(env.ADGUARD_PASSWORD || process.env.ADGUARD_PASSWORD || '');
const RAW_GEMINI_KEY = resolveEnvSecret(env.GEMINI_API_KEY || process.env.GEMINI_API_KEY || '');
const GEMINI_KEY = isPlaceholderSecret(RAW_GEMINI_KEY) ? '' : RAW_GEMINI_KEY;
const DEFAULT_GEMINI_MODEL = 'gemini-3.5-flash-lite';
const GEMINI_MODEL = env.GEMINI_MODEL || process.env.GEMINI_MODEL || DEFAULT_GEMINI_MODEL;
// gemini-3.5-flash-lite es estable y esta verificado en la API. El antiguo
// gemini-2.5-flash-lite esta en retirada (2026-10-20); el respaldo es 3.8 Flash.
const FALLBACK_GEMINI_MODEL = GEMINI_MODEL === DEFAULT_GEMINI_MODEL
  ? 'gemini-3.8-flash'
  : DEFAULT_GEMINI_MODEL;
let activeGeminiModel = GEMINI_MODEL;
let lastGeminiErrorAt = 0;

// ─── Modo de privacidad del analisis (Fase 3) ───────────────────────────────
// off       : cero llamadas externas; decide la heuristica local.
// local     : el dominio se analiza en un modelo local (Ollama por defecto).
// aggregate : a la nube solo viajan un hash con sal y metadatos estructurales.
// full      : se envia el dominio completo (maxima deteccion, cero privacidad).
const AI_MODE_RAW = (env.AI_MODE || process.env.AI_MODE || 'aggregate').toLowerCase();
const AI_MODE = ['off', 'local', 'local_xdr', 'aggregate', 'full'].includes(AI_MODE_RAW) ? AI_MODE_RAW : 'aggregate';
// Modo sombra obligatorio en local_xdr: por defecto no bloquea nunca en AdGuard.
const AI_LOCAL_DRY_RUN_RAW = String(env.AI_LOCAL_DRY_RUN || process.env.AI_LOCAL_DRY_RUN || '1').trim().toLowerCase();
const AI_LOCAL_DRY_RUN = !['0', 'false', 'no', 'off'].includes(AI_LOCAL_DRY_RUN_RAW);
const AI_XDR_URL = env.FORTRESS_XDR_URL || process.env.FORTRESS_XDR_URL || aiLlm.DEFAULT_XDR_URL;
const AI_XDR_TOKEN_PATH = env.FORTRESS_XDR_TOKEN || process.env.FORTRESS_XDR_TOKEN || aiLlm.DEFAULT_TOKEN_PATH;
const AI_USE_TOR_RAW = String(env.AI_USE_TOR || process.env.AI_USE_TOR || '1').trim().toLowerCase();
const AI_USE_TOR = !['0', 'false', 'no', 'off'].includes(AI_USE_TOR_RAW);
const AI_TOR_SOCKS_HOST = env.AI_TOR_SOCKS_HOST || process.env.AI_TOR_SOCKS_HOST || '127.0.0.1';
const AI_TOR_SOCKS_PORT = parseInt(env.AI_TOR_SOCKS_PORT || process.env.AI_TOR_SOCKS_PORT || '9050', 10);
const AI_LOCAL_URL = env.AI_LOCAL_URL || process.env.AI_LOCAL_URL || 'http://127.0.0.1:11434';
const AI_LOCAL_MODEL = env.AI_LOCAL_MODEL || process.env.AI_LOCAL_MODEL || 'llama3.2';
const AI_SALT_PATH = path.join(BASE_DIR, 'data', 'ai_salt.txt');

// Sal estable por instalacion: sin ella, el hash del dominio seria reversible
// por diccionario (los dominios son un espacio pequeno).
function ensureHashSalt() {
  const envSalt = resolveEnvSecret(env.AI_HASH_SALT || process.env.AI_HASH_SALT || '');
  if (envSalt) return envSalt;
  try {
    if (fs.existsSync(AI_SALT_PATH)) {
      const existing = fs.readFileSync(AI_SALT_PATH, 'utf8').trim();
      if (existing.length >= 16) return existing;
    }
    ensureDir(AI_SALT_PATH);
    const generated = crypto.randomBytes(24).toString('hex');
    fs.writeFileSync(AI_SALT_PATH, generated, { encoding: 'utf8', mode: 0o600 });
    return generated;
  } catch (e) {
    // F-18 (4j): sal efimera CSPRNG si falla el fichero; nunca una sal fija.
    return crypto.randomBytes(16).toString('hex');
  }
}

const HASH_SALT = ensureHashSalt();

// Normaliza dominios: minusculas, sin espacios, puntos Unicode a '.', sin
// puntos iniciales/finales y sin puntos duplicados.
function normalizeDomain(domain) {
  return String(domain || '')
    .trim()
    .toLowerCase()
    .replace(/[\u3002\uFF0E\uFF61]/g, '.')
    .replace(/^\.+|\.+$/g, '')
    .replace(/\.{2,}/g, '.');
}

// Veredicto exacto del modelo: solo MALICIOUS o SAFE tras normalizar comillas
// y puntuacion exterior. Cualquier otra respuesta es invalida y el llamador
// aplica la heuristica local (nunca .includes()).
function parseAiVerdict(rawAnswer) {
  const norm = String(rawAnswer == null ? '' : rawAnswer)
    .trim()
    .toUpperCase()
    .replace(/^[^A-Z]+|[^A-Z]+$/g, '');
  if (norm === 'MALICIOUS') return 'MALICIOUS';
  if (norm === 'SAFE') return 'SAFE';
  return null;
}

// Sustituye el dominio por un hash con sal + metadatos estructurales.
function redactDomain(domain) {
  const apex = extractApexLabel(domain);
  const entropy = calculateEntropy(apex);
  const digits = (apex.match(/\d/g) || []).length;
  const digest = crypto.createHash('sha256').update(HASH_SALT + normalizeDomain(domain)).digest('hex').slice(0, 20);
  // Sin TLD ni etiquetas en claro: solo metadatos agregados no reversibles.
  return `sha256:${digest} (apex_len=${apex.length}, entropy=${entropy.toFixed(2)}, digits=${digits})`;
}

// Los logs nunca exponen el dominio en claro salvo en AI_MODE=full, donde el
// usuario ha aceptado explicitamente que el dominio complete salga del equipo.
// En aggregate/local/off se usa el mismo hash con sal (sin TLD).
function formatDomainForLog(domain) {
  return AI_MODE === 'full' ? String(domain) : redactDomain(domain);
}

// Heuristica local: la misma que se usa en modo off o cuando no hay API.
// Deliberadamente conservadora para no romper servicios legitimos.
function heuristicVerdict(apex, entropy) {
  const digits = (apex.match(/\d/g) || []).length;
  const letters = (apex.match(/[a-z]/gi) || []).length;
  if (entropy > 4.3) return 'MALICIOUS';
  if (apex.length >= 20 && digits >= 3 && letters >= 3 && entropy > 3.6) return 'MALICIOUS';
  return 'SAFE';
}

function assertCredentials() {
  if (dpapiResolutionFailed && isPlaceholderSecret(AGH_PASS)) {
    log('❌ ERROR [DPAPI_RESOLVE_FAILED]: ADGUARD_PASSWORD no se pudo descifrar; no se enviaran peticiones HTTP.');
    return false;
  }
  if (isPlaceholderSecret(AGH_PASS)) {
    log('❌ ERROR: ADGUARD_PASSWORD falta o sigue con un valor de plantilla en config/.env.');
    return false;
  }
  if (AI_MODE !== 'off' && AI_MODE !== 'local' && AI_MODE !== 'local_xdr' && !GEMINI_KEY) {
    log('⚠️ AVISO: AI_MODE=' + AI_MODE + ' sin GEMINI_API_KEY valida; se usara la heuristica local.');
  }
  return true;
}

// Modelo local XDR (127.0.0.1:18443). Fail-closed a JS local si XDR no responde.
function askLocalXdrModel(domain, details, resolve, extra = {}) {
  try {
    if (aiFeedback.isAllowlisted(domain, { filePath: process.env.AI_FEEDBACK_FILE || aiFeedback.DEFAULT_PATH })) {
      resolve('SAFE');
      return;
    }
  } catch (e) { /* continuar si feedback no disponible */ }
  const apexLabel = extractApexLabel(domain);
  const opts = Object.assign({ qtype: (extra && extra.qtype) || 'A', status: (extra && extra.status) || 'NOERROR', answers: (extra && extra.answers) || null, beacon: (extra && extra.beacon) || null }, extra || {});
  const feats = aiFeatures.extractFeatures(domain, opts);
  const local = aiFeatures.localScore(domain, opts);
  const fallback = local.verdict === 'MALICIOUS' ? 'MALICIOUS' : heuristicVerdict(apexLabel, calculateEntropy(apexLabel));
  aiLlm.analyzeDomainViaXdr(domain, {
    baseUrl: AI_XDR_URL,
    tokenPath: AI_XDR_TOKEN_PATH,
    source: 'ai_dns_guard',
    timeoutMs: 4000,
    qtype: opts.qtype,
    status: opts.status,
    answers: opts.answers,
    beacon: opts.beacon,
    local_features: feats,
  }).then((res) => {
    if (!res || !res.ok) {
      log(`Aviso XDR no disponible (${res ? res.error : 'error'}); fallback JS local (${local.score}).`);
      resolve(fallback);
      return;
    }
    if (res.llm && res.llm.verdict === 'benign') {
      resolve('SAFE');
      return;
    }
    if (res.verdict === 'MALICIOUS') {
      resolve('MALICIOUS');
      return;
    }
    resolve('SAFE');
  }).catch(() => resolve(fallback));
}

// Modelo local (Ollama). El dominio no sale del equipo.
function askLocalModel(domain, details, resolve) {
  let settled = false;
  const done = (val) => { if (!settled) { settled = true; resolve(val); } };
  const fallback = () => heuristicVerdict(extractApexLabel(domain), calculateEntropy(extractApexLabel(domain)));
  const prompt = `You are a cybersecurity analyst. Answer only MALICIOUS or SAFE for the domain "${domain}". Details: ${details}`;
  const payload = JSON.stringify({ model: AI_LOCAL_MODEL, prompt, stream: false });

  let url;
  try {
    url = new URL(AI_LOCAL_URL + '/api/generate');
  } catch (e) {
    done(fallback());
    return;
  }

  const req = http.request({
    hostname: url.hostname,
    port: url.port || 11434,
    path: url.pathname,
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'Content-Length': Buffer.byteLength(payload) },
    agent: httpAgent,
    timeout: 20000,
  }, (res) => {
    let data = '';
    res.on('data', (chunk) => data += chunk);
    res.on('aborted', () => {
      req.destroy();
      done(fallback());
    });
    res.on('end', () => {
      try {
        const json = JSON.parse(data);
        const verdict = parseAiVerdict(json.response);
        done(verdict || fallback());
      } catch (e) {
        done(fallback());
      }
    });
    res.on('error', () => {
      req.destroy();
      done(fallback());
    });
  });
  req.on('error', () => {
    req.destroy();
    done(fallback());
  });
  req.on('timeout', () => {
    req.destroy();
    done(fallback());
  });
  req.write(payload);
  req.end();
}

const CACHE_TTL_MS = Math.max(1, parseInt(env.AI_CACHE_TTL_HOURS || process.env.AI_CACHE_TTL_HOURS || '24', 10)) * 3600 * 1000;
const BLOCK_TTL_HOURS = parseInt(env.AI_BLOCK_TTL_HOURS || process.env.AI_BLOCK_TTL_HOURS || '168', 10);
const BLOCK_TTL_MS = Number.isFinite(BLOCK_TTL_HOURS) && BLOCK_TTL_HOURS > 0 ? BLOCK_TTL_HOURS * 3600 * 1000 : 0;
const MAX_BLOCK_RULES = Math.max(10, parseInt(env.AI_MAX_BLOCK_RULES || process.env.AI_MAX_BLOCK_RULES || '500', 10));

// ─── Domain Cache (solo HMAC con sal y TTL, nunca dominios en claro) ────────
let checkedDomains = new Map();

function hashCacheKey(rawKey, salt = HASH_SALT) {
  const s = String(rawKey || '');
  if (s.startsWith('hmac:')) return s;
  return 'hmac:' + crypto.createHmac('sha256', salt).update(s).digest('hex').slice(0, 24);
}

function hasChecked(rawKey, cacheMap = checkedDomains, nowMs = Date.now(), ttlMs = CACHE_TTL_MS, salt = HASH_SALT) {
  const hk = hashCacheKey(rawKey, salt);
  const ts = cacheMap.get(hk);
  if (typeof ts !== 'number') return false;
  if (ttlMs > 0 && (nowMs - ts) >= ttlMs) {
    cacheMap.delete(hk);
    return false;
  }
  return true;
}

function markChecked(rawKey, cacheMap = checkedDomains, nowMs = Date.now(), salt = HASH_SALT) {
  const hk = hashCacheKey(rawKey, salt);
  cacheMap.set(hk, nowMs);
  return hk;
}

function loadCache() {
  if (!fs.existsSync(CACHE_PATH)) return;
  try {
    const raw = fs.readFileSync(CACHE_PATH, 'utf8');
    const parsed = JSON.parse(raw);
    const now = Date.now();
    let migrated = false;
    if (Array.isArray(parsed)) {
      migrated = true;
      for (const item of parsed) {
        if (typeof item === 'string' && item) {
          checkedDomains.set(hashCacheKey(item), now);
        }
      }
    } else if (parsed && typeof parsed === 'object' && parsed.entries && typeof parsed.entries === 'object') {
      for (const [k, ts] of Object.entries(parsed.entries)) {
        if (typeof ts === 'number' && (CACHE_TTL_MS <= 0 || (now - ts) < CACHE_TTL_MS)) {
          checkedDomains.set(hashCacheKey(k), ts);
        }
      }
    }
    if (migrated && require.main === module) {
      saveCache();
    }
  } catch (e) {
    checkedDomains = new Map();
  }
}

function saveCache() {
  try {
    const now = Date.now();
    const fresh = [];
    for (const [k, ts] of checkedDomains.entries()) {
      if (typeof ts === 'number' && (CACHE_TTL_MS <= 0 || (now - ts) < CACHE_TTL_MS)) {
        fresh.push([k, ts]);
      } else {
        checkedDomains.delete(k);
      }
    }
    const trimmed = fresh.slice(-10000);
    const payload = {
      version: 2,
      updatedAt: new Date(now).toISOString(),
      entries: Object.fromEntries(trimmed)
    };
    writeFileAtomic(CACHE_PATH, JSON.stringify(payload));
  } catch (e) { /* la cache es auxiliar; no debe tumbar el centinela */ }
}

loadCache();

// ─── Domain Timestamp History for C2 Beacon Detection ───────────────────────
const domainQueryTimes = new Map();

// Evict inactive domains from query history to prevent memory leaks
function pruneDomainQueryTimes() {
  const maxAge = 30 * 60 * 1000; // 30 minutes
  const now = Date.now();
  for (const [domain, times] of domainQueryTimes.entries()) {
    if (!Array.isArray(times) || times.length === 0) {
      domainQueryTimes.delete(domain);
      continue;
    }
    const newest = Math.max(...times);
    if (now - newest > maxAge) {
      domainQueryTimes.delete(domain);
    }
  }
  // Hard cap to 2000 entries
  if (domainQueryTimes.size > 2000) {
    let excess = domainQueryTimes.size - 2000;
    for (const key of domainQueryTimes.keys()) {
      if (excess-- <= 0) break;
      domainQueryTimes.delete(key);
    }
  }
}

// ─── Shannon Entropy Calculation ────────────────────────────────────────────
// H(X) = -Σ P(xi) * log2(P(xi))
// DGA domains typically exhibit entropy > 3.8 with length > 12
function calculateEntropy(str) {
  if (!str) return 0;
  const len = str.length;
  const frequencies = {};
  for (let i = 0; i < len; i++) {
    const c = str[i];
    frequencies[c] = (frequencies[c] || 0) + 1;
  }
  let entropy = 0;
  for (const c in frequencies) {
    const p = frequencies[c] / len;
    entropy -= p * Math.log2(p);
  }
  return entropy;
}

// ─── Apex / Registrable Domain Extraction ────────────────────────────────────
// Usa la Public Suffix List real incluida en config/public_suffix_list.dat
// (algoritmo oficial: reglas exactas, comodin *. y excepciones !). Si el
// fichero no esta disponible, mantiene la lista manual como respaldo local.
const PSL_PATH_CANDIDATES = [
  path.join(BASE_DIR, 'config', 'public_suffix_list.dat'),
  path.join(__dirname, 'config', 'public_suffix_list.dat'),
  path.join(__dirname, '..', 'config', 'public_suffix_list.dat')
];
let pslCache = null;
function loadPublicSuffixRules() {
  if (pslCache) return pslCache;
  const empty = { loaded: false, exact: new Set(), wildcard: new Set(), exception: new Set() };
  for (const candidate of PSL_PATH_CANDIDATES) {
    try {
      if (!candidate || !fs.existsSync(candidate)) continue;
      const exact = new Set();
      const wildcard = new Set();
      const exception = new Set();
      const raw = fs.readFileSync(candidate, 'utf8');
      for (const rawLine of raw.split(/\r?\n/)) {
        const line = rawLine.replace(/^\uFEFF/, '').trim().toLowerCase();
        if (!line || line.startsWith('//')) continue;
        const rule = line.split(/\s+/)[0];
        if (!rule) continue;
        if (rule.startsWith('!')) exception.add(rule.slice(1));
        else if (rule.startsWith('*.')) wildcard.add(rule.slice(2));
        else if (!rule.includes('*')) exact.add(rule);
      }
      if (exact.size > 0) {
        pslCache = { loaded: true, exact, wildcard, exception };
        return pslCache;
      }
    } catch (e) { /* probar siguiente candidato */ }
  }
  pslCache = empty;
  return pslCache;
}

function getPublicSuffixLength(labels) {
  const psl = loadPublicSuffixRules();
  if (!psl.loaded) return 0;
  const domain = labels.join('.');
  let best = 0;
  for (const rule of psl.exception) {
    const rl = rule.split('.');
    if (labels.length >= rl.length && labels.slice(-rl.length).join('.') === rule) {
      return Math.max(1, rl.length - 1);
    }
  }
  for (const rule of psl.exact) {
    const rl = rule.split('.');
    if (rl.length <= labels.length && rl.length > best && labels.slice(-rl.length).join('.') === rule) {
      best = rl.length;
    }
  }
  for (const base of psl.wildcard) {
    const bl = base.split('.');
    if (labels.length > bl.length && labels.slice(-bl.length).join('.') === base) {
      const suffixLen = bl.length + 1;
      if (suffixLen > best) best = suffixLen;
    }
  }
  return best > 0 ? best : 1;
}

const MULTI_PART_SUFFIXES = new Set([
  'co.uk', 'org.uk', 'ac.uk', 'gov.uk', 'me.uk', 'ltd.uk', 'plc.uk', 'net.uk', 'sch.uk',
  'com.es', 'org.es', 'nom.es', 'gob.es', 'edu.es',
  'com.br', 'org.br', 'net.br', 'gov.br', 'edu.br',
  'com.ar', 'org.ar', 'net.ar', 'gob.ar', 'edu.ar',
  'com.mx', 'org.mx', 'gob.mx', 'edu.mx',
  'com.co', 'org.co', 'gov.co', 'edu.co',
  'com.pe', 'org.pe', 'gob.pe', 'edu.pe',
  'com.au', 'net.au', 'org.au', 'edu.au', 'gov.au', 'asn.au',
  'co.nz', 'net.nz', 'org.nz', 'govt.nz', 'ac.nz',
  'co.jp', 'ne.jp', 'or.jp', 'ac.jp', 'go.jp', 'ed.jp',
  'co.kr', 'or.kr', 'ne.kr', 'go.kr', 'ac.kr',
  'com.cn', 'net.cn', 'org.cn', 'gov.cn', 'edu.cn',
  'com.tw', 'org.tw', 'net.tw', 'edu.tw', 'gov.tw',
  'com.hk', 'org.hk', 'net.hk', 'edu.hk', 'gov.hk',
  'com.sg', 'org.sg', 'net.sg', 'edu.sg', 'gov.sg',
  'com.my', 'org.my', 'net.my', 'edu.my', 'gov.my',
  'co.id', 'or.id', 'ac.id', 'go.id', 'web.id',
  'co.th', 'or.th', 'ac.th', 'go.th', 'in.th',
  'com.ph', 'org.ph', 'net.ph', 'edu.ph', 'gov.ph',
  'com.vn', 'org.vn', 'net.vn', 'edu.vn', 'gov.vn',
  'co.in', 'net.in', 'org.in', 'gen.in', 'firm.in', 'ind.in', 'ac.in', 'edu.in', 'gov.in',
  'co.za', 'org.za', 'net.za', 'gov.za', 'ac.za',
  'com.tr', 'org.tr', 'net.tr', 'gov.tr', 'edu.tr',
  'com.ua', 'org.ua', 'net.ua', 'gov.ua', 'edu.ua',
  'com.pl', 'net.pl', 'org.pl', 'gov.pl', 'edu.pl',
  'com.ru', 'net.ru', 'org.ru', 'pp.ru',
  'co.il', 'org.il', 'net.il', 'ac.il', 'gov.il',
  'com.eg', 'org.eg', 'net.eg', 'gov.eg', 'edu.eg',
  'com.ng', 'org.ng', 'net.ng', 'gov.ng', 'edu.ng',
  'com.pk', 'org.pk', 'net.pk', 'gov.pk', 'edu.pk',
  'com.sa', 'org.sa', 'net.sa', 'gov.sa', 'edu.sa'
]);
function extractApexLabel(domain) {
  const clean = normalizeDomain(domain);
  const parts = clean.split('.');
  if (parts.length <= 1) return parts[0] || '';
  let suffixLen = getPublicSuffixLength(parts);
  if (suffixLen <= 0) {
    const lastTwo = parts.slice(-2).join('.');
    suffixLen = (MULTI_PART_SUFFIXES.has(lastTwo) && parts.length >= 3) ? 2 : 1;
  }
  if (parts.length <= suffixLen) return parts[0] || '';
  return parts[parts.length - suffixLen - 1];
}
function isPunycodeLabel(label) {
  return /^xn--/i.test(String(label || ''));
}
function isIPv4Literal(value) {
  const parts = String(value || '').split('.');
  if (parts.length !== 4) return false;
  for (const part of parts) {
    if (!/^\d{1,3}$/.test(part)) return false;
    const n = Number(part);
    if (!Number.isInteger(n) || n < 0 || n > 255) return false;
  }
  return true;
}
function isSafeDomainName(domain) {
  if (typeof domain !== 'string') return false;
  if (domain.length < 3 || domain.length > 253) return false;
  if (/[\s\x00-\x1F\x7F]/.test(domain)) return false;
  const d = domain.toLowerCase();
  if (d.startsWith('.') || d.endsWith('.') || d.includes('..')) return false;
  if (!d.includes('.')) return false;
  if (isIPv4Literal(d)) return false;
  const labels = d.split('.');
  for (const label of labels) {
    if (label.length < 1 || label.length > 63) return false;
    if (!/^[a-z0-9-]+$/.test(label)) return false;
    if (label.startsWith('-') || label.endsWith('-')) return false;
  }
  const tld = labels[labels.length - 1];
  if (/^\d+$/.test(tld)) return false;
  return true;
}

// ─── Benign Domains & Developer Allowlist ────────────────────────────────────
// Reputable ecosystems, cloud platforms, and package repositories
const BENIGN_ROOTS = [
  'google.com', 'googleapis.com', 'gstatic.com', 'googleusercontent.com', 'youtube.com',
  'google', 'antigravity.google', 'run.app', 'gcr.io', 'pkg.dev',
  'microsoft.com', 'windows.com', 'live.com', 'office.com', 'azure.com', 'azure.net', 'azurewebsites.net',
  'github.com', 'github.io', 'gitlab.com', 'apple.com', 'icloud.com',
  'cloudflare.com', 'pages.dev', 'quad9.net', 'mullvad.net',
  'steamcommunity.com', 'steampowered.com', 'discord.com', 'discordapp.com',
  'spotify.com', 'netflix.com',
  'amazon.com', 'amazonaws.com', 'cloudfront.net', 'akamaized.net', 'fastly.net',
  'docker.com', 'docker.io', 'npmjs.org', 'npmjs.com', 'npm.org',
  'adguard-dns.com', 'adguard.com', 'wikipedia.org', 'bitdefender.net'
];

function isKnownBenign(domain) {
  const d = normalizeDomain(domain);
  for (const root of BENIGN_ROOTS) {
    if (d === root || d.endsWith('.' + root)) return true;
  }
  return false;
}

// Custom HTTP agents to avoid connection pooling leaks
const httpAgent = new http.Agent({ keepAlive: false, maxSockets: 4 });
const httpsAgent = new https.Agent({ keepAlive: false, maxSockets: 4 });

function buildTorSocksFrames(destHost, destPort, username, password) {
  const useAuth = Boolean(username && password);
  const greeting = useAuth
    ? Buffer.from([0x05, 0x02, 0x02, 0x00])
    : Buffer.from([0x05, 0x01, 0x00]);
  let auth = null;
  if (useAuth) {
    const uBuf = Buffer.from(String(username), 'utf8').subarray(0, 255);
    const pBuf = Buffer.from(String(password), 'utf8').subarray(0, 255);
    auth = Buffer.concat([Buffer.from([0x01, uBuf.length]), uBuf, Buffer.from([pBuf.length]), pBuf]);
  }
  const hostBuf = Buffer.from(String(destHost), 'utf8');
  if (hostBuf.length === 0 || hostBuf.length > 255) {
    throw new Error('Destino SOCKS5 invalido.');
  }
  const portBuf = Buffer.alloc(2);
  portBuf.writeUInt16BE(Number(destPort), 0);
  const connect = Buffer.concat([
    Buffer.from([0x05, 0x01, 0x00, 0x03, hostBuf.length]),
    hostBuf,
    portBuf
  ]);
  return { greeting, auth, connect };
}

function connectTlsViaTor(destHost, destPort, timeoutMs) {
  return new Promise((resolve, reject) => {
    const bucket = Math.floor(Date.now() / 600000);
    const sockPass = crypto.createHmac('sha256', HASH_SALT).update('gemini:' + bucket).digest('hex').slice(0, 20);
    let frames;
    try {
      frames = buildTorSocksFrames(destHost, destPort, 'ai-guard', sockPass);
    } catch (err) {
      reject(err);
      return;
    }

    const socket = net.connect({ host: AI_TOR_SOCKS_HOST, port: AI_TOR_SOCKS_PORT });
    let secure = null;
    let buffer = Buffer.alloc(0);
    let stage = 'greeting';
    let settled = false;

    const timer = setTimeout(() => fail(new Error('Timeout conectando a Tor SOCKS5 para Gemini.')), timeoutMs);

    function detachSocks() {
      socket.removeListener('data', onData);
      socket.removeListener('error', onError);
      socket.removeListener('close', onClose);
    }
    function fail(err) {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      detachSocks();
      if (secure && !secure.destroyed) secure.destroy();
      if (!socket.destroyed) socket.destroy();
      reject(err);
    }
    function onError(err) {
      fail(err);
    }
    function onClose() {
      fail(new Error('Socket Tor SOCKS5 cerrado durante el handshake.'));
    }
    function startTlsUpgrade() {
      detachSocks();
      if (buffer.length > 0) socket.unshift(buffer);
      secure = tls.connect({
        socket,
        servername: destHost,
        rejectUnauthorized: true,
        ALPNProtocols: ['http/1.1']
      });
      const onSecure = () => {
        if (settled) return;
        settled = true;
        clearTimeout(timer);
        secure.removeListener('error', onTlsErr);
        if (!secure.authorized) {
          secure.destroy();
          reject(new Error('Certificado TLS invalido para ' + destHost));
          return;
        }
        resolve(secure);
      };
      const onTlsErr = (err) => fail(err);
      secure.once('secureConnect', onSecure);
      secure.once('error', onTlsErr);
    }
    function onData(chunk) {
      buffer = Buffer.concat([buffer, chunk]);
      try {
        if (stage === 'greeting') {
          if (buffer.length < 2) return;
          if (buffer[0] !== 0x05) throw new Error('Version SOCKS5 invalida.');
          const method = buffer[1];
          buffer = buffer.subarray(2);
          if (method === 0x02 && frames.auth) {
            stage = 'auth';
            socket.write(frames.auth);
            if (buffer.length < 2) return;
          } else if (method === 0x00) {
            stage = 'connect';
            socket.write(frames.connect);
            if (buffer.length < 4) return;
          } else {
            throw new Error('Tor rechazo autenticacion SOCKS5.');
          }
        }
        if (stage === 'auth') {
          if (buffer.length < 2) return;
          if (buffer[0] !== 0x01 || buffer[1] !== 0x00) {
            throw new Error('Autenticacion SOCKS5 rechazada.');
          }
          buffer = buffer.subarray(2);
          stage = 'connect';
          socket.write(frames.connect);
        }
        if (stage === 'connect') {
          if (buffer.length < 4) return;
          if (buffer[0] !== 0x05) throw new Error('Respuesta SOCKS5 invalida.');
          if (buffer[1] !== 0x00) throw new Error('SOCKS5 CONNECT rechazado (codigo ' + buffer[1] + ').');
          const atyp = buffer[3];
          let addrLen = 0;
          if (atyp === 0x01) addrLen = 4;
          else if (atyp === 0x04) addrLen = 16;
          else if (atyp === 0x03) {
            if (buffer.length < 5) return;
            addrLen = 1 + buffer[4];
          } else {
            throw new Error('SOCKS5 ATYP desconocido.');
          }
          const total = 4 + addrLen + 2;
          if (buffer.length < total) return;
          buffer = buffer.subarray(total);
          startTlsUpgrade();
        }
      } catch (err) {
        fail(err);
      }
    }

    socket.on('connect', () => {
      socket.setNoDelay(true);
      socket.write(frames.greeting);
    });
    socket.on('data', onData);
    socket.on('error', onError);
    socket.on('close', onClose);
  });
}

// ─── AdGuard Home API Client ────────────────────────────────────────────────
function aghRequest(endpoint, method = 'GET', body = null) {
  return new Promise((resolve, reject) => {
    let settled = false;
    const safeResolve = (val) => { if (!settled) { settled = true; resolve(val); } };
    const safeReject = (err) => { if (!settled) { settled = true; reject(err); } };

    if (dpapiResolutionFailed || isPlaceholderSecret(AGH_PASS)) {
      safeReject(new Error(dpapiResolutionFailed ? 'DPAPI_RESOLVE_FAILED: no se envia ninguna peticion HTTP con secretos sin descifrar.' : 'AGH_CREDENTIALS_MISSING: ADGUARD_PASSWORD no valida.'));
      return;
    }

    const auth = Buffer.from(`${AGH_USER}:${AGH_PASS}`).toString('base64');
    const headers = {
      'Authorization': 'Basic ' + auth
    };
    if (body) {
      headers['Content-Type'] = 'application/json';
      headers['Content-Length'] = Buffer.byteLength(body);
    }
    const req = http.request({
      hostname: AGH_HOST,
      port: AGH_PORT,
      path: endpoint,
      method: method,
      headers: headers,
      agent: httpAgent,
      timeout: 10000
    }, (res) => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('aborted', () => {
        req.destroy();
        safeReject(new Error('AGH API response aborted by peer'));
      });
      res.on('end', () => {
        if (res.statusCode >= 200 && res.statusCode < 300) {
          try {
            safeResolve(data ? JSON.parse(data) : {});
          } catch (e) {
            safeResolve(data);
          }
        } else {
          const err = new Error(`AGH API ${res.statusCode}: ${data}`);
          err.statusCode = res.statusCode;
          safeReject(err);
        }
      });
      res.on('error', (err) => {
        req.destroy();
        safeReject(err);
      });
    });

    req.on('error', (err) => {
      req.destroy();
      safeReject(err);
    });
    req.on('timeout', () => {
      req.destroy(new Error('AGH API timeout'));
      safeReject(new Error('AGH API timeout'));
    });

    if (body) req.write(body);
    req.end();
  });
}

// ─── Gemini AI Threat Analysis ──────────────────────────────────────────────
// Queries Gemini API with contextual awareness of legitimate cloud hosts
function askGemini(domain, details, extra = {}) {
  return new Promise((resolve) => {
    let settled = false;
    const safeResolve = (val) => { if (!settled) { settled = true; resolve(val); } };

    const apexLabel = extractApexLabel(domain);
    const apexEntropy = calculateEntropy(apexLabel);

    // Enrutado por AI_MODE: nada sale del equipo salvo en aggregate/full.
    if (AI_MODE === 'off') {
      safeResolve(heuristicVerdict(apexLabel, apexEntropy));
      return;
    }
    if (AI_MODE === 'local') {
      askLocalModel(domain, details, safeResolve);
      return;
    }
    if (AI_MODE === 'local_xdr') {
      askLocalXdrModel(domain, details, safeResolve, extra);
      return;
    }
    if ((AI_MODE === 'aggregate' || AI_MODE === 'full') && !GEMINI_KEY) {
      safeResolve(heuristicVerdict(apexLabel, apexEntropy));
      return;
    }

    // En aggregate el modelo nunca ve el dominio: solo su hash con sal y
    // metadatos sin etiquetas en claro (details puede traer el apex label).
    const subject = AI_MODE === 'aggregate' ? redactDomain(domain) : domain;
    const safeDetails = AI_MODE === 'aggregate'
      ? String(details || '').replace(/Apex Label:\s*"[^"]*"/i, 'Apex Label: [redacted]')
      : details;
    const prompt = `You are an elite cybersecurity threat analyst. Analyze this domain metadata queried by a computer: "${subject}".
Details: ${safeDetails}
Analyze for Domain Generation Algorithms (DGA), botnet C2 beacons, infostealer beacons, phishing, or typosquatting.
IMPORTANT: Legitimate cloud hosting, developer platforms, CDN hostnames, and hash-based deployment IDs (such as on Google Cloud, AWS, Azure, Cloudflare, GitHub) are SAFE unless there is strong evidence of malicious C2 activity or malware payload hosting.
Reply with EXACTLY one word: "MALICIOUS" or "SAFE".`;

    const payload = JSON.stringify({
      contents: [{ parts: [{ text: prompt }] }]
    });

    async function queryModel(modelName, allowModelFallback) {
      let tlsSocket = null;
      const reqOptions = {
        hostname: 'generativelanguage.googleapis.com',
        path: `/v1beta/models/${encodeURIComponent(modelName)}:generateContent`,
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'Content-Length': Buffer.byteLength(payload),
          'x-goog-api-key': GEMINI_KEY
        },
        timeout: 15000
      };

      if (AI_USE_TOR) {
        try {
          tlsSocket = await connectTlsViaTor('generativelanguage.googleapis.com', 443, 15000);
          reqOptions.createConnection = () => tlsSocket;
          reqOptions.agent = false;
        } catch (torErr) {
          // Fail-closed de privacidad: nunca consultar a Google sin Tor si AI_USE_TOR=1.
          const now = Date.now();
          if (now - lastGeminiErrorAt > 300000) {
            log(`Aviso Tor Gemini (${torErr.message}); aplicando heuristica local sin fuga directa.`);
            lastGeminiErrorAt = now;
          }
          safeResolve(heuristicVerdict(apexLabel, apexEntropy));
          return;
        }
      } else {
        reqOptions.agent = httpsAgent;
      }

      const req = https.request(reqOptions, (res) => {
        let data = '';
        res.on('data', chunk => data += chunk);
        res.on('aborted', () => {
          req.destroy();
          if (tlsSocket && !tlsSocket.destroyed) tlsSocket.destroy();
          safeResolve(heuristicVerdict(apexLabel, apexEntropy));
        });
        res.on('end', () => {
          if (tlsSocket && !tlsSocket.destroyed) tlsSocket.destroy();
          if (res.statusCode === 404 && allowModelFallback && FALLBACK_GEMINI_MODEL !== modelName) {
            log(`Aviso: modelo Gemini "${modelName}" devolvio HTTP 404; cambiando automaticamente a "${FALLBACK_GEMINI_MODEL}".`);
            activeGeminiModel = FALLBACK_GEMINI_MODEL;
            queryModel(FALLBACK_GEMINI_MODEL, false);
            return;
          }
          if (res.statusCode !== 200) {
            const now = Date.now();
            if (now - lastGeminiErrorAt > 300000) {
              log(`Gemini HTTP ${res.statusCode} (modelo ${modelName}); aplicando heuristica local.`);
              lastGeminiErrorAt = now;
            }
            safeResolve(heuristicVerdict(apexLabel, apexEntropy));
            return;
          }
          try {
            const json = JSON.parse(data);
            const answer = json?.candidates?.[0]?.content?.parts?.[0]?.text || '';
            const verdict = parseAiVerdict(answer);
            if (!verdict) {
              safeResolve(heuristicVerdict(apexLabel, apexEntropy));
            } else {
              safeResolve(verdict);
            }
          } catch (e) {
            log(`Gemini respuesta invalida: ${e.message}`);
            safeResolve(heuristicVerdict(apexLabel, apexEntropy));
          }
        });
        res.on('error', (err) => {
          req.destroy();
          if (tlsSocket && !tlsSocket.destroyed) tlsSocket.destroy();
          const now = Date.now();
          if (now - lastGeminiErrorAt > 300000) {
            log(`Aviso de lectura Gemini (${err.code || err.message}); aplicando heuristica local.`);
            lastGeminiErrorAt = now;
          }
          safeResolve(heuristicVerdict(apexLabel, apexEntropy));
        });
      });

      req.on('error', (err) => {
        req.destroy();
        if (tlsSocket && !tlsSocket.destroyed) tlsSocket.destroy();
        const now = Date.now();
        if (now - lastGeminiErrorAt > 300000) {
          log(`Aviso de red Gemini (${err.code || err.message}); aplicando heuristica local.`);
          lastGeminiErrorAt = now;
        }
        safeResolve(heuristicVerdict(apexLabel, apexEntropy));
      });
      req.on('timeout', () => {
        req.destroy();
        if (tlsSocket && !tlsSocket.destroyed) tlsSocket.destroy();
        const now = Date.now();
        if (now - lastGeminiErrorAt > 300000) {
          log('Timeout consultando Gemini API (15s); aplicando heuristica local.');
          lastGeminiErrorAt = now;
        }
        safeResolve(heuristicVerdict(apexLabel, apexEntropy));
      });

      req.write(payload);
      req.end();
    }

    queryModel(activeGeminiModel, true);
  });
}

// ─── Block Domain & Quarantine TTL in AdGuard Home ──────────────────────────
const QUARANTINE_BACKUP_PATH = QUARANTINE_PATH + '.bak';

function parseQuarantinePayload(raw) {
  const parsed = JSON.parse(raw);
  if (parsed && typeof parsed.blocked === 'object' && parsed.blocked !== null) {
    return { ...parsed.blocked };
  }
  throw new Error('estructura de cuarentena invalida');
}

// B14: un JSON corrupto no puede devolver {} en silencio (un guardado posterior
// vaciaria la cuarentena). Se intenta el respaldo .bak y, si tambien falla, se
// propaga el error; nunca se sobrescribe el fichero corrupto.
function loadQuarantine() {
  if (!fs.existsSync(QUARANTINE_PATH)) return {};
  try {
    return parseQuarantinePayload(fs.readFileSync(QUARANTINE_PATH, 'utf8'));
  } catch (primaryErr) {
    log(`⚠️ AVISO: cuarentena corrupta en ${QUARANTINE_PATH}: ${primaryErr.message}. Intentando respaldo.`);
  }
  if (fs.existsSync(QUARANTINE_BACKUP_PATH)) {
    try {
      const recovered = parseQuarantinePayload(fs.readFileSync(QUARANTINE_BACKUP_PATH, 'utf8'));
      log('⚠️ Cuarentena recuperada desde el respaldo .bak.');
      return recovered;
    } catch (backupErr) {
      log(`❌ ERROR: respaldo de cuarentena tambien corrupto: ${backupErr.message}.`);
    }
  }
  throw new Error('cuarentena corrupta y sin respaldo valido; no se modifica');
}

function saveQuarantine(blockedObj) {
  const payload = {
    version: 1,
    updatedAt: new Date().toISOString(),
    blocked: blockedObj || {}
  };
  const json = JSON.stringify(payload, null, 2);
  // No se captura el error: la cuarentena es estado critico y debe informarse.
  writeFileAtomic(QUARANTINE_PATH, json);
  try {
    writeFileAtomic(QUARANTINE_BACKUP_PATH, json);
  } catch (backupErr) {
    log(`⚠️ AVISO: no se pudo actualizar el respaldo de cuarentena: ${backupErr.message}`);
  }
  return payload;
}

// B13 (Fase 4b): el ruido Decoy DNS usa d<10 hex>.<dominio base del pool>.
// No basta el prefijo: el dominio padre debe pertenecer al pool real de
// decoy_dns.js; si no, un atacante podria evadir DGA/Gemini con ese prefijo.
function isDecoyDomain(name) {
  const lower = normalizeDomain(name);
  const m = /^d[a-f0-9]{10}\.([a-z0-9.-]+)$/.exec(lower);
  return Boolean(m && isKnownDecoyBase(m[1]));
}

function reconcileQuarantineWithRules(quarantineObj, currentRules = []) {
  const ruleSet = new Set((currentRules || []).map((r) => String(r)));
  const next = {};
  const removed = [];
  for (const [domain, meta] of Object.entries(quarantineObj || {})) {
    if (ruleSet.has(`||${domain}^`)) next[domain] = meta;
    else removed.push(domain);
  }
  return { quarantine: next, changedQuarantine: removed.length > 0, removedDomains: removed };
}

function pruneExpiredQuarantine(quarantineObj, currentRules = [], nowMs = Date.now(), maxRules = MAX_BLOCK_RULES) {
  const nextQuarantine = { ...(quarantineObj || {}) };
  const prunedDomains = [];
  const activeEntries = [];

  for (const [domain, meta] of Object.entries(nextQuarantine)) {
    const expiresAt = meta && typeof meta.expiresAt === 'number' ? meta.expiresAt : null;
    if (expiresAt !== null && nowMs >= expiresAt) {
      delete nextQuarantine[domain];
      prunedDomains.push(domain);
    } else {
      const addedAtMs = meta && meta.addedAt ? new Date(meta.addedAt).getTime() : 0;
      activeEntries.push([domain, Number.isNaN(addedAtMs) ? 0 : addedAtMs]);
    }
  }

  if (maxRules > 0 && activeEntries.length > maxRules) {
    activeEntries.sort((a, b) => a[1] - b[1]);
    const excess = activeEntries.length - maxRules;
    for (let i = 0; i < excess; i++) {
      const oldestDomain = activeEntries[i][0];
      delete nextQuarantine[oldestDomain];
      prunedDomains.push(oldestDomain);
    }
  }

  const removeRuleSet = new Set(prunedDomains.map((d) => `||${d}^`));
  const nextRules = [];
  let changedRules = false;
  for (const rule of (currentRules || [])) {
    if (removeRuleSet.has(rule)) {
      changedRules = true;
      continue;
    }
    nextRules.push(rule);
  }

  return {
    quarantine: nextQuarantine,
    rules: nextRules,
    changedRules,
    changedQuarantine: prunedDomains.length > 0,
    prunedDomains
  };
}

async function rollbackFilteringRules(originalRules, context) {
  for (let attempt = 1; attempt <= 2; attempt++) {
    try {
      await aghRequest('/control/filtering/set_rules', 'POST', JSON.stringify({ rules: originalRules }));
      log(`Rollback de reglas (${context}) OK (intento ${attempt}).`);
      return true;
    } catch (rollbackErr) {
      if (attempt === 2) log(`ERROR rollback de reglas (${context}): ${rollbackErr.message}`);
    }
  }
  return false;
}

async function syncQuarantineExpiry() {
  const quarantine = loadQuarantine();
  if (Object.keys(quarantine).length === 0) return;
  const now = Date.now();
  const status = await aghRequest('/control/filtering/status');
  const originalRules = Array.isArray(status.user_rules) ? [...status.user_rules] : [];

  // Reconciliacion: una entrada de cuarentena sin su regla en AdGuard es
  // inconsistente y se retira. Ningun cambio de cuarentena se guarda antes de
  // confirmar las reglas cuando hace falta set_rules.
  const reconciled = reconcileQuarantineWithRules(quarantine, originalRules);
  const workingQuarantine = reconciled.quarantine;
  const hasAnyExpiredOrExcess =
    Object.keys(workingQuarantine).length > MAX_BLOCK_RULES ||
    Object.values(workingQuarantine).some((m) => m && typeof m.expiresAt === 'number' && now >= m.expiresAt);
  if (hasAnyExpiredOrExcess) {
    const res = pruneExpiredQuarantine(workingQuarantine, originalRules, now, MAX_BLOCK_RULES);
    const quarantineChanged = res.changedQuarantine || reconciled.changedQuarantine;
    if (res.changedRules) {
      // Primero AdGuard confirma set_rules; solo despues se persiste la cuarentena.
      await aghRequest('/control/filtering/set_rules', 'POST', JSON.stringify({ rules: res.rules }));
      if (quarantineChanged) {
        try {
          saveQuarantine(res.quarantine);
        } catch (saveErr) {
          await rollbackFilteringRules(originalRules, 'tras fallo guardando cuarentena');
          throw saveErr;
        }
      }
      log(`🧹 Cuarentena expirada/acotada liberada para ${res.prunedDomains.length} dominio(s): ${res.prunedDomains.map(formatDomainForLog).join(', ')}`);
    } else if (quarantineChanged) {
      saveQuarantine(res.quarantine);
      log(`🧹 Cuarentena expirada/acotada sin reglas afectadas para ${res.prunedDomains.length} dominio(s): ${res.prunedDomains.map(formatDomainForLog).join(', ')}`);
    }
    return;
  }

  if (reconciled.changedQuarantine) {
    // Sin cambios de reglas (la lectura de status ya confirma el estado actual):
    // solo se retiran entradas de cuarentena huerfanas.
    saveQuarantine(workingQuarantine);
    log(`🧹 Cuarentena reconciliada: ${reconciled.removedDomains.length} entrada(s) sin regla eliminada(s): ${reconciled.removedDomains.map(formatDomainForLog).join(', ')}`);
  }
}

async function blockDomain(domain, reason = 'AI verdict') {
  const clean = String(domain || '').toLowerCase().trim();
  if (!isSafeDomainName(clean)) {
    log('Bloqueo rechazado: nombre de dominio invalido para regla AdGuard.');
    return false;
  }
  try {
    const status = await aghRequest('/control/filtering/status');
    const originalRules = Array.isArray(status.user_rules) ? [...status.user_rules] : [];
    const now = Date.now();
    const res = pruneExpiredQuarantine(loadQuarantine(), originalRules, now, Math.max(1, MAX_BLOCK_RULES - 1));
    const rules = [...res.rules];
    const quarantine = { ...res.quarantine };
    const blockRule = `||${clean}^`;
    let rulesDirty = res.changedRules;
    let rulesApplied = false;

    if (!rules.includes(blockRule)) {
      rules.push(blockRule);
      rulesDirty = true;
      log(`🚨 DOMINIO MALICIOSO DETECTADO Y BLOQUEADO (${BLOCK_TTL_HOURS > 0 ? BLOCK_TTL_HOURS + 'h' : 'permanente'}): ${formatDomainForLog(clean)}`);
    }
    quarantine[clean] = {
      addedAt: new Date(now).toISOString(),
      expiresAt: BLOCK_TTL_MS > 0 ? (now + BLOCK_TTL_MS) : null,
      reason: String(reason || 'AI verdict').slice(0, 120)
    };
    if (rulesDirty) {
      await aghRequest('/control/filtering/set_rules', 'POST', JSON.stringify({ rules }));
      rulesApplied = true;
    }
    try {
      saveQuarantine(quarantine);
    } catch (saveErr) {
      if (rulesApplied) {
        await rollbackFilteringRules(originalRules, 'tras fallo guardando cuarentena (bloqueo)');
      }
      throw saveErr;
    }
    return true;
  } catch (e) {
    log(`Error al aplicar bloqueo de ${formatDomainForLog(clean)}: ${e.message}`);
    return false;
  }
}

async function unblockDomainCli(domain) {
  const target = String(domain || '').toLowerCase().trim();
  if (!target || !isSafeDomainName(target)) {
    console.error('Uso: node ai_dns_guard.js --unblock <dominio-valido>');
    return 2;
  }
  if (dpapiResolutionFailed) {
    console.error('ERROR [DPAPI_RESOLVE_FAILED]: ADGUARD_PASSWORD no se pudo descifrar; no se envia ninguna peticion HTTP.');
    return 5;
  }
  if (isPlaceholderSecret(AGH_PASS)) {
    console.error('ERROR: ADGUARD_PASSWORD no valido; no se puede confirmar el desbloqueo en AdGuard Home.');
    return 1;
  }
  let originalRules = null;
  let rulesChanged = false;
  try {
    const status = await aghRequest('/control/filtering/status');
    originalRules = Array.isArray(status.user_rules) ? [...status.user_rules] : [];
    const blockRule = `||${target}^`;
    const rules = originalRules.filter((r) => r !== blockRule);
    rulesChanged = rules.length !== originalRules.length;
    if (rulesChanged) {
      await aghRequest('/control/filtering/set_rules', 'POST', JSON.stringify({ rules }));
    }
  } catch (e) {
    console.error('Error actualizando AdGuard Home: ' + e.message);
    return 1;
  }
  let quarantine;
  try {
    quarantine = loadQuarantine();
  } catch (qErr) {
    if (rulesChanged && originalRules) {
      await rollbackFilteringRules(originalRules, 'tras fallo leyendo cuarentena (desbloqueo)');
    }
    console.error('ERROR leyendo cuarentena tras desbloqueo: ' + qErr.message);
    return 1;
  }
  const existed = Boolean(quarantine[target]);
  if (existed) {
    const nextQuarantine = { ...quarantine };
    delete nextQuarantine[target];
    try {
      saveQuarantine(nextQuarantine);
    } catch (saveErr) {
      if (rulesChanged && originalRules) {
        await rollbackFilteringRules(originalRules, 'tras fallo guardando cuarentena (desbloqueo)');
      }
      console.error('ERROR guardando cuarentena tras desbloqueo: ' + saveErr.message);
      return 1;
    }
  }
  try {
    aiFeedback.recordUnblock(target, { reason: existed ? 'quarantine-unblock' : 'manual-unblock' }, {
      filePath: process.env.AI_FEEDBACK_FILE || aiFeedback.DEFAULT_PATH,
    });
  } catch (fbErr) {
    console.error('Aviso: no se pudo guardar feedback HMAC: ' + fbErr.message);
  }
  console.log(`Desbloqueado ${target} (estaba en cuarentena=${existed}).`);
  return 0;
}

// ─── C2 Beaconing Detection Heuristic ───────────────────────────────────────
// Detects periodic query patterns indicative of C2 beacon callbacks.
// Requires 3+ timestamps. Flags intervals between 10s-300s with stddev < 4s.
function detectBeaconing(times) {
  if (times.length < 3) return null;
  const sorted = [...times].sort((a, b) => a - b);
  const diffs = [];
  for (let i = 1; i < sorted.length; i++) {
    diffs.push((sorted[i] - sorted[i - 1]) / 1000); // Convert to seconds
  }
  const avg = diffs.reduce((a, b) => a + b, 0) / diffs.length;
  // If queries happen between 10s and 300s apart (typical C2 interval range)
  if (avg >= 10 && avg <= 300) {
    const variance = diffs.reduce((a, b) => a + Math.pow(b - avg, 2), 0) / diffs.length;
    const stddev = Math.sqrt(variance);
    // Standard deviation under 4 seconds indicates machine periodicity (low jitter)
    if (stddev < 4.0) {
      return { avg, stddev };
    }
  }
  return null;
}

function recordDomainTimestamp(map, qname, itemTime, maxEntries = 10) {
  if (!Number.isFinite(itemTime)) return [];
  if (!map.has(qname)) {
    map.set(qname, []);
  }
  const times = map.get(qname);
  if (!times.includes(itemTime)) {
    times.push(itemTime);
    // El querylog de AdGuard puede venir del mas nuevo al mas viejo. Mantener
    // el array ordenado ascendente evita que shift() descarte el mas reciente.
    times.sort((a, b) => a - b);
    const limit = Math.max(1, Number(maxEntries) || 10);
    while (times.length > limit) times.shift();
  }
  return times;
}

// ─── Main Scan Loop with Concurrency Lock ───────────────────────────────────
let isScanning = false;
let lastScanErrorAt = 0;
let authLockoutUntil = 0;

async function scanRecentQueries() {
  if (isScanning) return;
  if (Date.now() < authLockoutUntil) return;
  isScanning = true;

  try {
    const data = await aghRequest(`/control/querylog?limit=${QUERY_LIMIT}`);
    const logs = data.data || [];
    const candidates = new Map();
    const now = Date.now();

    for (const item of logs) {
      const qname = item.question?.name?.toLowerCase()?.trim();
      if (!qname) continue;

      // B13: excluir el ruido Decoy DNS antes de registrar timestamps o analizar.
      if (isDecoyDomain(qname)) continue;

      // Skip local, arpa, root, Tor hidden services, and known benign domains
      if (
        qname.length < 5 ||
        !qname.includes('.') ||
        qname.endsWith('.arpa') ||
        qname.endsWith('.local') ||
        qname.endsWith('.home') ||
        qname.endsWith('.lan') ||
        qname.endsWith('.onion') || // Never flag Tor .onion 56-char base32 hashes
        isKnownBenign(qname)
      ) {
        continue;
      }

      // Record unique query timestamps for beaconing detection
      const itemTime = item.time ? new Date(item.time).getTime() : now;
      if (!Number.isNaN(itemTime)) {
        recordDomainTimestamp(domainQueryTimes, qname, itemTime, 10);
      }

      // Only flag for analysis if not already checked
      if (!hasChecked(qname, checkedDomains, now) && !candidates.has(qname)) {
        const qtype = String(item.question?.type || 'A').toUpperCase();
        const status = String(item.status || 'NOERROR').toUpperCase();
        const answers = Array.isArray(item.answer)
          ? item.answer
            .map((a) => ({ ip: a?.value || '', ttl: a?.ttl != null ? Number(a.ttl) : null, type: a?.type || '' }))
            .filter((a) => a.ip)
          : null;
        candidates.set(qname, { qtype, status, answers });
      }
    }

    // ── Phase 1: Analyze New Domains (DGA / Phishing / Tunneling / Fast-Flux) ──
    for (const [domain, meta] of candidates.entries()) {
      markChecked(domain, checkedDomains, now);

      // Extract the registrable apex label instead of random container subdomains
      const apexLabel = extractApexLabel(domain);
      const entropy = calculateEntropy(apexLabel);
      const punycodeApex = isPunycodeLabel(apexLabel);
      const localEval = aiFeatures.localScore(domain, meta);

      // Dispara si hay DGA apex O puntuacion local v4.5 sospechosa (phishing/homoglifos/tunneling/Fast-Flux)
      const isSuspicious =
        entropy > 3.85 ||
        ((!punycodeApex) && apexLabel.length > 20 && /\d/.test(apexLabel)) ||
        localEval.score >= 45;

      if (isSuspicious) {
        const apexDetail = AI_MODE === 'full' ? `Apex Label: "${apexLabel}"` : 'Apex Label: [redacted]';
        const reasonTag = localEval.score >= 45 ? `local=${localEval.score}` : `entropia=${entropy.toFixed(2)}`;
        log(`🔍 Inspeccionando dominio sospechoso (${reasonTag}, qtype=${meta.qtype}): ${formatDomainForLog(domain)} [label: ${AI_MODE === 'full' ? apexLabel : '[redacted]'}]`);
        const verdict = await askGemini(
          domain,
          `${apexDetail}, Entropy: ${entropy.toFixed(2)}, LocalScore: ${localEval.score}, QType: ${meta.qtype}, Status: ${meta.status}`,
          { qtype: meta.qtype, status: meta.status, answers: meta.answers, local_features: localEval.features }
        );
        log(`   🤖 Veredicto IA: ${verdict} para ${formatDomainForLog(domain)}`);
        if (AI_MODE === 'local_xdr') {
          try { aiBaseline.recordScore(entropy, new Date(now).getHours(), process.env.AI_BASELINE_FILE || aiBaseline.DEFAULT_PATH); } catch (e) { /* linea base no critica */ }
        }
        if (verdict === 'MALICIOUS') {
          if (AI_MODE === 'local_xdr' && AI_LOCAL_DRY_RUN) {
            log(`   🧪 DRY_RUN local_xdr: no se bloquea ${formatDomainForLog(domain)} en AdGuard.`);
          } else {
            await blockDomain(domain, `AI ${reasonTag}`);
          }
        }
        await new Promise(r => setTimeout(r, AI_RATE_DELAY_MS));
      }
    }

    // ── Phase 2: Analyze C2 Beaconing Heuristics ──
    for (const [domain, times] of domainQueryTimes.entries()) {
      if (hasChecked(`beacon:${domain}`, checkedDomains, now)) continue;
      const beacon = detectBeaconing(times);
      if (beacon) {
        markChecked(`beacon:${domain}`, checkedDomains, now);
        log(`⚠️ ALERTA DE BEACONING PERIÓDICO DETECTADO (~${beacon.avg.toFixed(1)}s, stddev: ${beacon.stddev.toFixed(2)}s): ${formatDomainForLog(domain)}`);
        const beaconCv = beacon.avg > 0 ? (beacon.stddev / beacon.avg) : 1;
        const verdict = await askGemini(domain, `Periodic query interval: ~${beacon.avg.toFixed(1)}s, jitter stddev: ${beacon.stddev.toFixed(2)}s`, { beacon: { avg: beacon.avg, stddev: beacon.stddev, cv: Number(beaconCv.toFixed(4)), count: 5 }, qtype: 'A' });
        log(`   🤖 Veredicto IA para Beaconing: ${verdict} en ${formatDomainForLog(domain)}`);
        if (verdict === 'MALICIOUS') {
          if (AI_MODE === 'local_xdr' && AI_LOCAL_DRY_RUN) {
            log(`   🧪 DRY_RUN local_xdr: no se bloquea beaconing ${formatDomainForLog(domain)} en AdGuard.`);
          } else {
            await blockDomain(domain, `C2 beacon avg=${beacon.avg.toFixed(1)}s`);
          }
        }
        await new Promise(r => setTimeout(r, AI_RATE_DELAY_MS));
      }
    }

    // Maintenance: expire old quarantines, prune old entries and persist cache
    await syncQuarantineExpiry();
    pruneDomainQueryTimes();
    saveCache();
  } catch (e) {
    const now = Date.now();
    if (e && (e.statusCode === 401 || e.statusCode === 403 || e.statusCode === 429)) {
      authLockoutUntil = now + 31 * 60 * 1000;
      log(`❌ ERROR de autenticacion HTTP ${e.statusCode} en AdGuard Home (${AGH_HOST}:${AGH_PORT}). Escaneo pausado 31 min para evitar bloqueo del panel web (revisa ADGUARD_PASSWORD y AGH_PORT en config/.env).`);
      lastScanErrorAt = now;
    } else if (now - lastScanErrorAt > 300000) {
      log(`Aviso en escaneo: ${e.message}`);
      lastScanErrorAt = now;
    }
  } finally {
    isScanning = false;
  }
}

// ─── Startup ────────────────────────────────────────────────────────────────
async function main() {
  const argv = process.argv.slice(2);
  if (argv.includes('--list-blocked')) {
    let q;
    try {
      q = loadQuarantine();
    } catch (e) {
      console.error('ERROR leyendo cuarentena: ' + e.message);
      process.exit(1);
    }
    const keys = Object.keys(q);
    if (keys.length === 0) {
      console.log('Cuarentena IA vacia.');
    } else {
      for (const d of keys) {
        const meta = q[d] || {};
        console.log(`${d} | expiresAt=${meta.expiresAt ? new Date(meta.expiresAt).toISOString() : 'never'} | reason=${meta.reason || ''}`);
      }
    }
    process.exit(0);
  }
  if (argv.includes('--ai-status')) {
    const feats = aiFeatures;
    console.log(JSON.stringify({
      mode: AI_MODE,
      dry_run: AI_MODE === 'local_xdr' ? AI_LOCAL_DRY_RUN : null,
      xdr_url: AI_XDR_URL,
      baseline: aiBaseline.summary(aiBaseline.load(process.env.AI_BASELINE_FILE || aiBaseline.DEFAULT_PATH)),
      feedback: aiFeedback.stats(process.env.AI_FEEDBACK_FILE || aiFeedback.DEFAULT_PATH),
      local_prefilter: typeof feats.localScore === 'function',
    }, null, 2));
    process.exit(0);
  }
  if (argv.includes('--feedback-stats')) {
    console.log(JSON.stringify(aiFeedback.stats(process.env.AI_FEEDBACK_FILE || aiFeedback.DEFAULT_PATH), null, 2));
    process.exit(0);
  }
  const unblockIdx = argv.indexOf('--unblock');
  if (unblockIdx !== -1) {
    const code = await unblockDomainCli(argv[unblockIdx + 1]);
    process.exit(code);
  }

  if (!assertCredentials()) {
    process.exit(dpapiResolutionFailed ? 4 : 1);
  }

  log('🛡️ AI DNS Guard v2.2 (modo ' + AI_MODE + ' + DGA Apex + C2 Beaconing + Cloud Protect) activo.');
  log('   📁 Base: ' + BASE_DIR);
  log('   🔗 AdGuard Home: http://' + AGH_HOST + ':' + AGH_PORT);
  if (AI_MODE === 'aggregate' || AI_MODE === 'full') {
    log('   🤖 Modelo Gemini: ' + GEMINI_MODEL);
    log('   🧅 Ruta Gemini API: ' + (AI_USE_TOR ? ('Tor SOCKS5 ' + AI_TOR_SOCKS_HOST + ':' + AI_TOR_SOCKS_PORT + ' (fail-closed)') : 'HTTPS directo (AI_USE_TOR=0)'));
  } else if (AI_MODE === 'local_xdr') {
    log('   🛰️  Modelo local XDR: ' + AI_XDR_URL + ' (sin nube)');
    log('   🧅 Ruta nube Gemini: desactivada en modo ' + AI_MODE);
  } else if (AI_MODE === 'local') {
    log('   🏠 Modelo local: ' + AI_LOCAL_URL + ' (' + AI_LOCAL_MODEL + ')');
    log('   🧅 Ruta nube Gemini: desactivada en modo local');
  } else {
    log('   🛑 Modelo IA: desactivado (AI_MODE=off)');
  }
  log('   ⏱️  Intervalo de escaneo: ' + (SCAN_INTERVAL_MS / 1000) + 's');
  if (AI_MODE === 'aggregate') {
    log('   🔒 Privacidad: solo se envia un hash con sal del dominio (nunca el nombre).');
  } else if (AI_MODE === 'full') {
    log('   ⚠️  Privacidad: AI_MODE=full envia el dominio completo a la API de Gemini.');
  } else if (AI_MODE === 'local') {
    log('   🏠 Privacidad: analisis local en ' + AI_LOCAL_URL + ' (' + AI_LOCAL_MODEL + ').');
  } else if (AI_MODE === 'local_xdr') {
    log('   🛰️  Modo local_xdr: XDR en ' + AI_XDR_URL + ' (DRY_RUN=' + (AI_LOCAL_DRY_RUN ? '1' : '0') + ').');
  } else {
    log('   🛑 Privacidad: AI_MODE=off, sin llamadas externas.');
  }

  scanRecentQueries();
  const scanTimer = setInterval(scanRecentQueries, SCAN_INTERVAL_MS);

  function gracefulShutdown(signal) {
    log('🛑 Recibida senal ' + signal + '. Cerrando centinela de forma limpia...');
    try {
      clearInterval(scanTimer);
      saveCache();
      httpAgent.destroy();
      httpsAgent.destroy();
    } catch (e) { /* silent */ }
    process.exit(0);
  }

  process.on('SIGINT', () => gracefulShutdown('SIGINT'));
  process.on('SIGTERM', () => gracefulShutdown('SIGTERM'));
  process.on('SIGBREAK', () => gracefulShutdown('SIGBREAK'));
}

if (require.main === module) {
  main();
}

module.exports = {
  AI_MODE,
  AI_LOCAL_DRY_RUN,
  AI_USE_TOR,
  askLocalXdrModel,
  aiFeatures,
  aiBaseline,
  aiFeedback,
  aiLlm,
  resolveEnvSecret,
  normalizeDomain,
  parseAiVerdict,
  buildTorSocksFrames,
  hashCacheKey,
  hasChecked,
  markChecked,
  pruneExpiredQuarantine,
  calculateEntropy,
  extractApexLabel,
  isPunycodeLabel,
  isSafeDomainName,
  formatDomainForLog,
  isDecoyDomain,
  detectBeaconing,
  recordDomainTimestamp,
  isKnownBenign,
  isPlaceholderSecret,
  redactDomain,
  heuristicVerdict,
  writeFileAtomic,
  loadQuarantine,
  saveQuarantine,
  reconcileQuarantineWithRules,
  syncQuarantineExpiry,
  blockDomain,
  unblockDomainCli,
  loadPublicSuffixRules,
  getPublicSuffixLength,
};
