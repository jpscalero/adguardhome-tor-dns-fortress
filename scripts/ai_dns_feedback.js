'use strict';
/*
 * IA-5: almacen de feedback alimentado por --unblock. Los dominios nunca se
 * guardan en claro: solo HMAC-SHA256 con sal.
 */
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const IS_DEPLOYED = fs.existsSync(path.join(__dirname, 'AdGuardHome.exe')) ||
  fs.existsSync(path.join(__dirname, 'AdGuardHome.yaml'));
const BASE_DIR = process.env.FORTRESS_DIR || (IS_DEPLOYED ? __dirname : path.resolve(__dirname, '..'));
const DEFAULT_PATH = process.env.AI_FEEDBACK_FILE || path.join(BASE_DIR, 'data', 'ai_feedback.json');
const SALT_PATH = process.env.AI_SALT_FILE || path.join(BASE_DIR, 'data', 'ai_salt.txt');

function getSalt(explicitSalt) {
  if (explicitSalt) return String(explicitSalt);
  if (process.env.AI_FEEDBACK_SALT) return String(process.env.AI_FEEDBACK_SALT);
  try {
    if (fs.existsSync(SALT_PATH)) {
      const s = fs.readFileSync(SALT_PATH, 'utf8').trim();
      if (s.length >= 16) return s;
    }
  } catch (e) { /* usar sal efimera */ }
  return crypto.randomBytes(16).toString('hex');
}

function hashDomain(domain, salt) {
  return crypto.createHmac('sha256', String(salt)).update(String(domain || '').trim().toLowerCase()).digest('hex').slice(0, 32);
}

function load(filePath = DEFAULT_PATH) {
  try {
    const parsed = JSON.parse(fs.readFileSync(filePath, 'utf8'));
    if (parsed && typeof parsed === 'object' && Array.isArray(parsed.entries)) return parsed;
  } catch (e) { /* nuevo */ }
  return { version: 1, entries: [], updatedAt: null };
}

function save(state, filePath = DEFAULT_PATH) {
  const payload = JSON.stringify(state, null, 2);
  const dir = path.dirname(filePath);
  if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true });
  const tmp = filePath + '.' + process.pid + '.' + crypto.randomBytes(4).toString('hex') + '.tmp';
  fs.writeFileSync(tmp, payload, 'utf8');
  fs.renameSync(tmp, filePath);
  return payload;
}

function recordUnblock(domain, meta = {}, opts = {}) {
  const filePath = opts.filePath || DEFAULT_PATH;
  const salt = getSalt(opts.salt);
  const state = load(filePath);
  const entry = {
    domain_hmac: hashDomain(domain, salt),
    ts: new Date().toISOString(),
    action: 'unblock',
    reason: String(meta.reason || 'manual-unblock').slice(0, 80),
    verdict: String(meta.verdict || 'MALICIOUS').slice(0, 20),
    entropy: Number.isFinite(Number(meta.entropy)) ? Number(Number(meta.entropy).toFixed(2)) : null,
  };
  state.entries.push(entry);
  if (state.entries.length > 2000) state.entries = state.entries.slice(-2000);
  state.updatedAt = entry.ts;
  if (opts.persist !== false) save(state, filePath);
  return entry;
}

function isAllowlisted(domain, opts = {}) {
  const filePath = opts.filePath || DEFAULT_PATH;
  const state = load(filePath);
  const entries = state.entries || [];
  if (!entries.length) return false;
  const salt = getSalt(opts.salt);
  const h = hashDomain(domain, salt);
  return entries.some((e) => e && e.action === 'unblock' && e.domain_hmac === h);
}

function stats(filePath = DEFAULT_PATH) {
  const state = load(filePath);
  const entries = state.entries || [];
  const byDay = {};
  for (const e of entries) {
    const day = String(e.ts || '').slice(0, 10);
    byDay[day] = (byDay[day] || 0) + 1;
  }
  return {
    total: entries.length,
    unique: new Set(entries.map((e) => e.domain_hmac)).size,
    lastAt: entries.length ? entries[entries.length - 1].ts : null,
    byDay,
  };
}

module.exports = {
  DEFAULT_PATH,
  getSalt,
  hashDomain,
  load,
  save,
  recordUnblock,
  isAllowlisted,
  stats,
};
