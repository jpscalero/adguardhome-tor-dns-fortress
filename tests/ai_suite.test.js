'use strict';
/* Suite Fase 6 (XDR v4): IA DNS local, feedback HMAC, loopback y puente. */
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const guard = require(path.join(root, 'scripts', 'ai_dns_guard.js'));
const decoy = require(path.join(root, 'scripts', 'decoy_dns.js'));
const bridge = require(path.join(root, 'scripts', 'doh-tor-bridge.js'));
const features = require(path.join(root, 'scripts', 'ai_dns_features.js'));
const baseline = require(path.join(root, 'scripts', 'ai_dns_baseline.js'));
const feedback = require(path.join(root, 'scripts', 'ai_dns_feedback.js'));
const llm = require(path.join(root, 'scripts', 'ai_dns_llm.js'));

test('ai_suite: AI_MODE por defecto aggregate y local_xdr soportado en codigo', () => {
  // Aislar el entorno (FORTRESS_DIR/ENV_FILE) para validar el default real del codigo
  const { execFileSync } = require('node:child_process');
  const cleanEnv = Object.assign({}, process.env, {
    FORTRESS_DIR: path.join(os.tmpdir(), 'fortress_no_existe_' + process.pid),
    ENV_FILE: path.join(os.tmpdir(), 'fortress_no_env_' + process.pid),
    AI_MODE: '',
    AI_LOCAL_DRY_RUN: '',
  });
  const out = execFileSync(process.execPath, ['-e', "const g=require('./scripts/ai_dns_guard.js'); console.log(JSON.stringify({mode:g.AI_MODE, dry:g.AI_LOCAL_DRY_RUN}))"], { cwd: root, env: cleanEnv, encoding: 'utf8' });
  const parsed = JSON.parse(out.trim().split(/\r?\n/).pop());
  assert.strictEqual(parsed.mode, 'aggregate');
  assert.strictEqual(parsed.dry, true, 'dry-run debe ser 1 por defecto');
  const src = fs.readFileSync(path.join(root, 'scripts', 'ai_dns_guard.js'), 'utf8');
  assert.ok(src.includes("'local_xdr'"));
  assert.ok(src.includes('AI_LOCAL_DRY_RUN'));
  assert.ok(src.includes('aiBaseline.recordScore'));
  assert.ok(src.includes('aiFeedback.recordUnblock'));
  assert.ok(guard.AI_LOCAL_DRY_RUN === true, 'dry-run debe ser 1 por defecto');
});

test('ai_suite: v4.5 features phishing/homoglifos/Levenshtein, qtype/NXDOMAIN/Fast-Flux/beacon', () => {
  assert.ok(features.phishingScore('paypal-secure-login-verify.xyz') >= 50);
  assert.ok(features.phishingScore('paypa1-account-update.top') >= 50);
  assert.ok(features.phishingScore('login.microsoftonline.com') === 0);
  assert.ok(features.phishingScore('www.google.com') === 0);
  assert.strictEqual(features.levenshtein('gogle', 'google'), 1);
  assert.strictEqual(features.normalizeHomoglyphs('paypa1'), 'paypai');
  const f = features.extractFeatures('abcdef123456.tun.example.com', { qtype: 'TXT', status: 'NXDOMAIN' });
  assert.strictEqual(f.qtype, 'TXT');
  assert.strictEqual(f.nxdomain, true);
  assert.ok(f.subdomainLength > 0);
  assert.ok(f.beaconCv === null || typeof f.beaconCv === 'number');
  assert.ok(features.fastFluxScore({ ips: ['203.0.113.1', '198.51.100.2', '192.0.2.3'], ttl: 30, asns: ['1', '2', '3'] }) >= 70);
  const reg = features.detectBeaconingWithJitter([0, 10000, 20050, 30000, 40100]);
  assert.strictEqual(reg.detected, true);
  assert.ok(reg.cv <= 0.22);
  const irr = features.detectBeaconingWithJitter([0, 3000, 19000, 22000, 61000]);
  assert.strictEqual(irr.detected, false);
});

test('ai_suite: v4.5 guard no imprime Gemini fuera de aggregate/full y envia payload enriquecido', () => {
  const src = fs.readFileSync(path.join(root, 'scripts', 'ai_dns_guard.js'), 'utf8');
  assert.ok(src.includes("if (AI_MODE === 'aggregate' || AI_MODE === 'full')"));
  assert.ok(src.includes('local_features: feats'));
  assert.ok(src.includes('beacon: opts.beacon'));
  assert.ok(src.includes('qtype: opts.qtype'));
  const llmsrc = fs.readFileSync(path.join(root, 'scripts', 'ai_dns_llm.js'), 'utf8');
  for (const k of ['qtype', 'status', 'answers', 'beacon', 'local_features']) {
    assert.ok(llmsrc.includes(k + ':'), 'payload XDR debe incluir ' + k);
  }
});

test('ai_suite: pre-filtro JS local puntua DGA y respeta dominios benignos', () => {
  const safe = features.localScore('www.google.com');
  assert.strictEqual(safe.verdict, 'SAFE');
  assert.ok(safe.score < 45);
  const dga = features.localScore('x7f2k9q1m4z8p3a9c2v7b1n5q8r4t6y.com');
  assert.ok(dga.score >= 45, 'dominio aleatorio debe ser al menos sospechoso');
  assert.ok(dga.verdict !== 'SAFE');
  const f = features.extractFeatures('a1b2c3d4.ejemplo.com');
  assert.strictEqual(f.labelCount, 3);
  assert.strictEqual(typeof f.entropy, 'number');
});

test('ai_suite: linea base Welford persiste solo numeros y detecta anomalia', () => {
  const tmp = path.join(os.tmpdir(), 'ai_baseline_' + process.pid + '.json');
  try { fs.unlinkSync(tmp); } catch (e) { /* ok */ }
  const state = baseline.load(tmp);
  for (let i = 0; i < 20; i++) baseline.update(state, 10, 3.0 + (i % 2 ? 0.05 : -0.05));
  assert.strictEqual(state.hours['10'].n, 20);
  assert.ok(Math.abs(state.hours['10'].mean - 3.0) < 0.05);
  const anomaly = baseline.isAnomaly(state, 10, 5.5);
  assert.strictEqual(anomaly.anomaly, true);
  const normal = baseline.isAnomaly(state, 10, 3.0);
  assert.strictEqual(normal.anomaly, false);
  baseline.save(state, tmp);
  const raw = fs.readFileSync(tmp, 'utf8');
  assert.ok(!raw.includes('"domain"'));
  const loaded = baseline.load(tmp);
  assert.strictEqual(loaded.hours['10'].n, 20);
  try { fs.unlinkSync(tmp); } catch (e) { /* ok */ }
});

test('ai_suite: feedback HMAC nunca guarda el dominio en claro', () => {
  const tmp = path.join(os.tmpdir(), 'ai_feedback_' + process.pid + '.json');
  try { fs.unlinkSync(tmp); } catch (e) { /* ok */ }
  const salt = 'sal-de-prueba-0123456789abcdef';
  const entry = feedback.recordUnblock('secreto-malicioso.ejemplo.com', { reason: 'test' }, { filePath: tmp, salt });
  assert.match(entry.domain_hmac, /^[0-9a-f]{32}$/);
  assert.strictEqual(feedback.isAllowlisted('secreto-malicioso.ejemplo.com', { filePath: tmp, salt }), true);
  assert.strictEqual(feedback.isAllowlisted('otro-dominio.ejemplo.com', { filePath: tmp, salt }), false);
  const raw = fs.readFileSync(tmp, 'utf8');
  assert.ok(!raw.includes('secreto-malicioso'));
  assert.ok(!raw.includes('ejemplo.com'));
  const st = feedback.stats(tmp);
  assert.strictEqual(st.total, 1);
  assert.strictEqual(st.unique, 1);
  try { fs.unlinkSync(tmp); } catch (e) { /* ok */ }
});

test('ai_suite: v4.5.1 guard usa localScore en scanRecentQueries, respeta allowlist y redacta label', () => {
  const src = fs.readFileSync(path.join(root, 'scripts', 'ai_dns_guard.js'), 'utf8');
  assert.ok(src.includes('const localEval = aiFeatures.localScore(domain, meta);'));
  assert.ok(src.includes('localEval.score >= 45'));
  assert.ok(src.includes('aiFeedback.isAllowlisted(domain'));
  assert.ok(src.includes("AI_MODE === 'full' ? apexLabel : '[redacted]'"));
});

test('ai_suite: cliente LLM rechaza URLs no loopback fail-closed', async () => {
  assert.strictEqual(llm.isLoopbackHost('127.0.0.1'), true);
  assert.strictEqual(llm.isLoopbackHost('localhost'), true);
  assert.strictEqual(llm.isLoopbackHost('8.8.8.8'), false);
  assert.throws(() => llm.validateLoopbackUrl('http://example.com/v1'), /no loopback/);
  assert.throws(() => llm.validateLoopbackUrl('https://192.168.1.10:18443/v1'), /no loopback/);
  assert.strictEqual(llm.validateLoopbackUrl('http://127.0.0.1:18443/v1/health').hostname, '127.0.0.1');
  const res = await llm.analyzeDomainViaXdr('example.com', {
    baseUrl: 'http://10.0.0.5:18443', token: 'x'.repeat(40),
  });
  assert.strictEqual(res.ok, false);
});

test('ai_suite: decoy clasico por defecto, NXDOMAIN separado y sincronizado con guard', () => {
  assert.strictEqual(decoy.DECOY_MODE, 'classic');
  assert.strictEqual(typeof decoy.nextMarkovState, 'function');
  const q = decoy.buildDecoyQueryName('mit.edu');
  assert.strictEqual(decoy.isDecoyQueryName(q), true);
  assert.strictEqual(guard.isDecoyDomain(q), true);
  assert.strictEqual(decoy.isDecoyQueryName('d0123456789.example.com'), false);
  assert.strictEqual(guard.isDecoyDomain('d0123456789.example.com'), false);
  const src = fs.readFileSync(path.join(root, 'scripts', 'decoy_dns.js'), 'utf8');
  assert.ok(src.includes('expectedNxdomain'));
  assert.ok(src.includes("DECOY_MODE || 'classic'"));
  assert.ok(src.includes('ENOTFOUND'));
});

test('ai_suite: puente mantiene UCB1 opt-in desactivado por defecto', () => {
  assert.strictEqual(bridge.isAdaptiveRouting(), false);
  assert.strictEqual(typeof bridge.ucbScore, 'function');
  const src = fs.readFileSync(path.join(root, 'scripts', 'doh-tor-bridge.js'), 'utf8');
  assert.ok(src.includes('DOH_ADAPTIVE_ROUTING'));
  assert.ok(src.includes("process.env.DOH_ADAPTIVE_ROUTING || '0'"));
  assert.ok(src.includes('adaptiveRouting: DOH_ADAPTIVE_ROUTING'));
});

test('ai_suite: despliegue plano incluye los modulos nuevos y triage PowerShell', () => {
  const install = fs.readFileSync(path.join(root, 'scripts', 'install_fortress.ps1'), 'utf8');
  for (const f of ['ai_dns_features.js', 'ai_dns_baseline.js', 'ai_dns_feedback.js', 'ai_dns_llm.js', 'ai-fortress-triage.ps1']) {
    assert.ok(install.includes('"' + f + '"'), 'falta ' + f + ' en scriptsToCopy');
  }
  const triage = path.join(root, 'scripts', 'ai-fortress-triage.ps1');
  assert.ok(fs.existsSync(triage));
  const bytes = fs.readFileSync(triage);
  assert.deepStrictEqual(Array.from(bytes.subarray(0, 3)), [0xEF, 0xBB, 0xBF], 'triage debe tener BOM UTF-8');
  const tsrc = bytes.toString('utf8');
  assert.ok(tsrc.includes('audit-filter-lists.ps1'));
  assert.ok(tsrc.includes('supplyChain'));
  const pkg = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.version, '3.0.0');
  assert.strictEqual(pkg.scripts['test:ai'], 'node --test tests/ai_suite.test.js');
});
