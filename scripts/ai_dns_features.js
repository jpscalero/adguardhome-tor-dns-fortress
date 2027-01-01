'use strict';
/*
 * IA-1 JS local v4.5: pre-filtro rapido de dominios y fallback autonomo cuando el
 * daemon XDR esta apagado. Sin dependencias npm y sin red.
 * Incluye phishing/homoglifos/Levenshtein, subdominios, qtype, NXDOMAIN,
 * Fast-Flux y beaconing con jitter (CV <= 0.22).
 */

function normalize(domain) {
  return String(domain || '').trim().toLowerCase().replace(/\.+$/g, '');
}

function shannonEntropy(text) {
  const s = String(text || '');
  if (!s) return 0;
  const freq = Object.create(null);
  for (const ch of s) freq[ch] = (freq[ch] || 0) + 1;
  let h = 0;
  for (const k of Object.keys(freq)) {
    const p = freq[k] / s.length;
    h -= p * Math.log2(p);
  }
  return h;
}

function normalizeHomoglyphs(text) {
  return String(text || '')
    .toLowerCase()
    .replace(/rn/g, 'm')
    .replace(/vv/g, 'w')
    .replace(/0/g, 'o')
    .replace(/[1l]/g, 'i')
    .replace(/3/g, 'e')
    .replace(/5/g, 's')
    .replace(/7/g, 't')
    .replace(/4/g, 'a')
    .replace(/@/g, 'a')
    .replace(/\$/g, 's');
}

function levenshtein(a, b) {
  a = String(a || '');
  b = String(b || '');
  if (a === b) return 0;
  if (a.length < b.length) { const t = a; a = b; b = t; }
  let prev = Array.from({ length: b.length + 1 }, (_, i) => i);
  for (let i = 1; i <= a.length; i++) {
    const cur = [i];
    for (let j = 1; j <= b.length; j++) {
      cur.push(Math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1)));
    }
    prev = cur;
  }
  return prev[b.length];
}

const PHISH_BRANDS = [
  'google', 'microsoft', 'apple', 'amazon', 'paypal', 'netflix', 'facebook', 'instagram',
  'whatsapp', 'telegram', 'github', 'gitlab', 'dropbox', 'adobe', 'oracle', 'cisco',
  'santander', 'bbva', 'caixabank', 'sabadell', 'bankinter', 'unicaja', 'correos',
  'dhl', 'fedex', 'ups', 'amazonaws', 'azure', 'office365', 'outlook', 'icloud',
  'steam', 'discord', 'spotify', 'tiktok', 'twitter', 'linkedin', 'yahoo', 'binance',
  'coinbase', 'bitcoin', 'metamask', 'airbnb', 'booking', 'uber', 'glovo', 'mercadona',
  'elcorteingles', 'renfe', 'endesa', 'iberdrola', 'movistar', 'vodafone', 'orange',
  'bankofamerica', 'chase', 'wellsfargo', 'citibank', 'hsbc', 'barclays', 'stripe',
];
const PHISH_KEYWORDS = [
  'login', 'secure', 'verify', 'verification', 'account', 'update', 'billing', 'session',
  'signin', 'wallet', 'confirm', 'recover', 'unlock', 'suspended', 'alert', 'password',
  'support', 'invoice', 'payment', 'validate',
];
const ABUSED_TLDS = ['xyz', 'top', 'online', 'site', 'club', 'info', 'click', 'work', 'zip', 'mov', 'tk', 'gq', 'cf', 'ml', 'buzz', 'icu', 'rest', 'monster'];
const OFFICIAL_SUFFIXES = [
  '.google.com', '.googleapis.com', '.gstatic.com', '.microsoft.com', '.microsoftonline.com',
  '.office.com', '.office365.com', '.live.com', '.windows.net', '.apple.com', '.icloud.com',
  '.amazon.com', '.amazonaws.com', '.cloudfront.net', '.paypal.com', '.netflix.com',
  '.facebook.com', '.instagram.com', '.whatsapp.com', '.github.com', '.githubusercontent.com',
  '.dropbox.com', '.adobe.com', '.oracle.com', '.cisco.com', '.santander.es', '.bbva.es',
  '.caixabank.es', '.sabadell.es', '.bankinter.com', '.correos.es', '.dhl.com', '.fedex.com',
  '.ups.com', '.bankofamerica.com', '.chase.com', '.wellsfargo.com', '.citibank.com', '.hsbc.com', '.stripe.com',
];

const BENIGN_SUFFIXES = [
  'windowsupdate.com', 'microsoft.com', 'msftncsi.com', 'apple.com',
  'googleapis.com', 'gstatic.com', 'cloudflare.com', 'amazonaws.com',
  'azure.com', 'windows.net', 'live.com', 'office.com', 'mozilla.org',
  'github.com', 'githubusercontent.com', 'npmjs.org', 'pypi.org',
  'cloudfront.net', 'appspot.com', 'jsdelivr.net', 'fastly.net', 'akamaized.net',
  'digicert.com', 'shopify.com', 'githubassets.com', 'pythonhosted.org',
];

function isLikelyBenign(domain) {
  const d = normalize(domain);
  const all = BENIGN_SUFFIXES.concat(OFFICIAL_SUFFIXES.map((s) => s.replace(/^\./, '')));
  return all.some((s) => d === s || d.endsWith('.' + s));
}

// Detector heuristico de phishing/typosquatting/homoglifos (0..100)
function phishingScore(domain) {
  const d = normalize(domain);
  if (!d || !d.includes('.')) return 0;
  if (isLikelyBenign(d)) return 0;
  const labels = d.split('.').filter(Boolean);
  const apex = labels.length >= 2 ? labels[labels.length - 2] : labels[0];
  const tld = labels[labels.length - 1] || '';
  const rawLabels = labels.slice(0, -1).join('');
  const norm = normalizeHomoglyphs(rawLabels);
  // variante que mapea 1->l (paypa1 -> paypal) y conserva l como l
  const normAlt = rawLabels.replace(/rn/g, 'm').replace(/vv/g, 'w').replace(/0/g, 'o').replace(/1/g, 'l').replace(/3/g, 'e').replace(/5/g, 's').replace(/@/g, 'a').replace(/\$/g, 's');
  const normAltApex = apex.replace(/rn/g, 'm').replace(/vv/g, 'w').replace(/0/g, 'o').replace(/1/g, 'l').replace(/3/g, 'e').replace(/5/g, 's').replace(/@/g, 'a').replace(/\$/g, 's');
  const normApex = normalizeHomoglyphs(apex);
  const embeddedBrand = PHISH_BRANDS.some((b) => (b.length >= 4 || b === 'dhl') && (rawLabels.includes(b) || norm.includes(b) || normAlt.includes(b)));
  const keyword = PHISH_KEYWORDS.some((k) => d.includes(k) || norm.includes(k) || normalizeHomoglyphs(d).includes(k));
  let typo = false;
  if (!embeddedBrand && apex.length >= 3 && apex.length <= 20) {
    for (const b of PHISH_BRANDS) {
      if (Math.abs(normApex.length - b.length) <= 2 && (levenshtein(normApex, b) <= 2 || levenshtein(normAltApex, b) <= 2)) { typo = true; break; }
    }
  }
  const badTld = ABUSED_TLDS.includes(tld);
  let score = 0;
  if (embeddedBrand && keyword) score += 55;
  else if (embeddedBrand && badTld) score += 45;
  else if (embeddedBrand) score += 25;
  if (typo && keyword) score += 55;
  else if (typo) score += 40;
  if (keyword && badTld) score += 25;
  return Math.max(0, Math.min(100, score));
}

function subdomainFeatures(domain) {
  const d = normalize(domain);
  const labels = d.split('.').filter(Boolean);
  const subLabels = labels.length > 2 ? labels.slice(0, -2) : [];
  const sub = subLabels.join('.');
  return {
    subdomainLength: sub.length,
    subdomainLabels: subLabels.length,
    subdomainEntropy: shannonEntropy(sub),
    subdomainDigitRatio: sub.length ? (sub.match(/\d/g) || []).length / sub.length : 0,
    maxLabelLength: labels.reduce((m, l) => Math.max(m, l.length), 0),
  };
}

// Fast-Flux: varias IPs en >=3 ASNs distintos o TTL<60 con >=4 IPs
function fastFluxScore(answers) {
  if (!answers) return 0;
  let ips = [];
  let ttl = null;
  let asns = new Set();
  if (Array.isArray(answers)) {
    for (const a of answers) {
      if (typeof a === 'string') ips.push(a);
      else if (a && typeof a === 'object') {
        if (a.ip) ips.push(a.ip);
        if (a.ttl != null && ttl == null) ttl = Number(a.ttl);
        if (a.asn != null) asns.add(String(a.asn));
      }
    }
  } else if (typeof answers === 'object') {
    ips = Array.isArray(answers.ips) ? answers.ips : [];
    if (answers.ttl != null) ttl = Number(answers.ttl);
    if (Array.isArray(answers.asns)) asns = new Set(answers.asns.map(String));
  }
  let score = 0;
  if (asns.size >= 3) score = 85 + Math.min(10, (asns.size - 3) * 2);
  else if (asns.size === 2 && ips.length >= 3) score = 55;
  if (ttl != null && ttl < 60 && ips.length >= 4) score = Math.max(score, 78);
  return score;
}

// Beaconing con jitter: coeficiente de variacion <= 0.22
function detectBeaconingWithJitter(times) {
  if (!Array.isArray(times) || times.length < 4) return { detected: false, cv: null, count: times ? times.length : 0 };
  const sorted = times.map(Number).filter((n) => Number.isFinite(n)).sort((a, b) => a - b);
  const intervals = [];
  for (let i = 1; i < sorted.length; i++) {
    const dt = sorted[i] - sorted[i - 1];
    if (dt > 0) intervals.push(dt);
  }
  if (intervals.length < 3) return { detected: false, cv: null, count: intervals.length };
  const mean = intervals.reduce((a, b) => a + b, 0) / intervals.length;
  const variance = intervals.reduce((a, b) => a + (b - mean) ** 2, 0) / intervals.length;
  const stddev = Math.sqrt(variance);
  const cv = mean > 0 ? stddev / mean : 1;
  const detected = cv <= 0.22;
  return { detected, cv: Number(cv.toFixed(4)), mean: Number(mean.toFixed(2)), stddev: Number(stddev.toFixed(2)), count: sorted.length, score: detected ? 90 : 0 };
}

function extractFeatures(domain, opts = {}) {
  const d = normalize(domain);
  const labels = d.split('.').filter(Boolean);
  const apex = labels.length >= 2 ? labels[labels.length - 2] : (labels[0] || '');
  const n = apex.length || 1;
  const digits = (apex.match(/\d/g) || []).length;
  const vowels = (apex.match(/[aeiou]/g) || []).length;
  const hyphens = (apex.match(/-/g) || []).length;
  const bigrams = [];
  for (let i = 0; i < apex.length - 1; i++) bigrams.push(apex.slice(i, i + 2));
  const entropy = shannonEntropy(apex);
  const uniqueRatio = apex.length ? new Set(apex).size / apex.length : 0;
  const isPunycode = Boolean(apex.startsWith('xn--'));
  const sub = subdomainFeatures(d);
  const qtype = String(opts.qtype || 'A').toUpperCase();
  const status = String(opts.status || 'NOERROR').toUpperCase();
  const beaconInfo = opts.beacon || (opts.times ? detectBeaconingWithJitter(opts.times) : null);
  return {
    length: d.length,
    labelCount: labels.length,
    apexLength: apex.length,
    digits,
    digitsRatio: digits / n,
    vowelsRatio: vowels / n,
    hyphenRatio: hyphens / n,
    entropy,
    uniqueRatio,
    bigramDiversity: bigrams.length ? new Set(bigrams).size / bigrams.length : 0,
    tldLength: labels.length > 1 ? labels[labels.length - 1].length : 0,
    isPunycode,
    likelyBenign: isLikelyBenign(d),
    qtype,
    status,
    isTxtOrNull: qtype === 'TXT' || qtype === 'NULL',
    nxdomain: status === 'NXDOMAIN' || status === '3',
    phishingScore: phishingScore(d),
    fastFluxScore: fastFluxScore(opts.answers || null),
    beaconing: Boolean(beaconInfo && beaconInfo.detected),
    beaconCv: beaconInfo && beaconInfo.cv != null ? beaconInfo.cv : null,
    subdomainLength: sub.subdomainLength,
    subdomainLabels: sub.subdomainLabels,
    subdomainEntropy: sub.subdomainEntropy,
    subdomainDigitRatio: sub.subdomainDigitRatio,
    maxLabelLength: sub.maxLabelLength,
  };
}

// Puntuacion 0..100 orientada a DGA/tunneling/phishing; conservadora con punycode.
function localScore(domain, opts = {}) {
  const f = extractFeatures(domain, opts);
  let score = 0;
  if (!f.apexLength) return { score: 0, verdict: 'SAFE', features: f };
  if (f.likelyBenign) score -= 35;
  if (f.entropy > 3.85) score += 35;
  if (f.entropy > 4.2) score += 15;
  if (!f.isPunycode && f.apexLength > 20 && f.digits >= 1) score += 30;
  if (f.digitsRatio > 0.25) score += 15;
  if (f.apexLength >= 40) score += 25;
  if (f.uniqueRatio > 0.85 && f.apexLength > 10) score += 10;
  if (f.labelCount >= 4 && f.apexLength >= 30) score += 10;
  if (f.subdomainLength >= 30 && f.subdomainEntropy > 3.6) score += 35;
  if (f.subdomainLength >= 45 && f.subdomainEntropy > 4.0) score += 20;
  if (f.isTxtOrNull && f.subdomainLength >= 25) score += 20;
  if (f.nxdomain && f.subdomainLength >= 25) score += 10;
  score += Math.round(f.phishingScore * 0.9);
  score += Math.round(f.fastFluxScore * 0.9);
  if (f.beaconing) score += 45;
  score = Math.max(0, Math.min(100, score));
  return {
    score,
    verdict: score >= 70 ? 'MALICIOUS' : (score >= 45 ? 'SUSPICIOUS' : 'SAFE'),
    features: f,
  };
}

module.exports = {
  normalize,
  shannonEntropy,
  extractFeatures,
  localScore,
  isLikelyBenign,
  BENIGN_SUFFIXES,
  normalizeHomoglyphs,
  levenshtein,
  phishingScore,
  subdomainFeatures,
  fastFluxScore,
  detectBeaconingWithJitter,
  PHISH_BRANDS,
  PHISH_KEYWORDS,
  ABUSED_TLDS,
};
