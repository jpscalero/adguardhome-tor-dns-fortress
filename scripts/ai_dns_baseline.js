'use strict';
/*
 * IA-2: linea base horaria con Welford. Solo persiste numeros (sin dominios).
 */
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const IS_DEPLOYED = fs.existsSync(path.join(__dirname, 'AdGuardHome.exe')) ||
  fs.existsSync(path.join(__dirname, 'AdGuardHome.yaml'));
const BASE_DIR = process.env.FORTRESS_DIR || (IS_DEPLOYED ? __dirname : path.resolve(__dirname, '..'));
const DEFAULT_PATH = process.env.AI_BASELINE_FILE || path.join(BASE_DIR, 'data', 'ai_baseline.json');

function emptyHour() {
  return { n: 0, mean: 0, m2: 0, min: null, max: null };
}

function load(filePath = DEFAULT_PATH) {
  try {
    const parsed = JSON.parse(fs.readFileSync(filePath, 'utf8'));
    if (parsed && typeof parsed === 'object' && parsed.hours && typeof parsed.hours === 'object') {
      return parsed;
    }
  } catch (e) { /* fichero ausente o corrupto: empezar de cero */ }
  return { version: 1, hours: {}, updatedAt: null, saltHash: null };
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

// Welford: actualiza la estadistica de la hora (0..23) con un valor numerico.
function update(state, hour, value) {
  const h = String(Math.max(0, Math.min(23, Number(hour) || 0)));
  const bucket = state.hours[h] || emptyHour();
  const x = Number(value);
  if (!Number.isFinite(x)) return bucket;
  bucket.n += 1;
  const delta = x - bucket.mean;
  bucket.mean += delta / bucket.n;
  const delta2 = x - bucket.mean;
  bucket.m2 += delta * delta2;
  bucket.min = bucket.min === null ? x : Math.min(bucket.min, x);
  bucket.max = bucket.max === null ? x : Math.max(bucket.max, x);
  state.hours[h] = bucket;
  state.updatedAt = new Date().toISOString();
  return bucket;
}

function stddev(bucket) {
  if (!bucket || bucket.n < 2) return 0;
  return Math.sqrt(bucket.m2 / (bucket.n - 1));
}

// z-score robusto: si la desviacion es 0, usa una banda minima.
function zScore(bucket, value) {
  if (!bucket || bucket.n < 3) return 0;
  const sd = stddev(bucket);
  const denom = sd > 0.05 ? sd : 0.05;
  return (Number(value) - bucket.mean) / denom;
}

function isAnomaly(state, hour, value, threshold = 3.0) {
  const bucket = state.hours[String(Math.max(0, Math.min(23, Number(hour) || 0)))];
  if (!bucket || bucket.n < 5) return { anomaly: false, z: 0, samples: bucket ? bucket.n : 0 };
  const z = zScore(bucket, value);
  return { anomaly: Math.abs(z) >= threshold, z, samples: bucket.n };
}

function summary(state) {
  const hours = state && state.hours ? state.hours : {};
  let samples = 0;
  for (const k of Object.keys(hours)) samples += Number(hours[k].n) || 0;
  return { hoursTracked: Object.keys(hours).length, samples, updatedAt: state ? state.updatedAt : null };
}

function recordScore(score, hour = new Date().getHours(), filePath = DEFAULT_PATH) {
  const state = load(filePath);
  update(state, hour, score);
  save(state, filePath);
  return state;
}

module.exports = {
  DEFAULT_PATH,
  emptyHour,
  load,
  save,
  update,
  stddev,
  zScore,
  isAnomaly,
  summary,
  recordScore,
};
