'use strict';
const assert = require('node:assert');
const fs = require('node:fs');
const http = require('node:http');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const repo = path.resolve(__dirname, "..", "..");
const base = fs.mkdtempSync(path.join(os.tmpdir(), 'fortress-ai-'));
const configDir = path.join(base, 'config');
const dataDir = path.join(base, 'data');
const logsDir = path.join(base, 'logs');
fs.mkdirSync(configDir, { recursive: true });
fs.mkdirSync(dataDir, { recursive: true });
fs.mkdirSync(logsDir, { recursive: true });

let serverRules = [];
let postCalls = [];
let failNextPost = 0;
let quarantineAtPost = null;
const quarantinePath = path.join(dataDir, 'ai_quarantine.json');
const expectedAuth = 'Basic ' + Buffer.from('admin:S3cretPass!2026').toString('base64');

const server = http.createServer((req, res) => {
  if (req.headers.authorization !== expectedAuth) {
    res.statusCode = 401;
    res.end(JSON.stringify({ error: 'unauthorized' }));
    return;
  }
  if (req.method === 'GET' && req.url === '/control/filtering/status') {
    res.statusCode = 200;
    res.setHeader('Content-Type', 'application/json');
    res.end(JSON.stringify({ enabled: true, user_rules: serverRules }));
    return;
  }
  if (req.method === 'POST' && req.url === '/control/filtering/set_rules') {
    let body = '';
    req.on('data', (c) => body += c);
    req.on('end', () => {
      const parsed = JSON.parse(body || '{}');
      let qSnapshot = null;
      try { qSnapshot = fs.existsSync(quarantinePath) ? fs.readFileSync(quarantinePath, 'utf8') : null; } catch (e) { qSnapshot = 'READ_ERROR'; }
      postCalls.push({ rules: parsed.rules, qSnapshot });
      if (failNextPost > 0) {
        failNextPost--;
        res.statusCode = 500;
        res.end(JSON.stringify({ error: 'simulated failure' }));
        return;
      }
      serverRules = parsed.rules;
      quarantineAtPost = qSnapshot;
      res.statusCode = 200;
      res.setHeader('Content-Type', 'application/json');
      res.end(JSON.stringify({}));
    });
    return;
  }
  res.statusCode = 404;
  res.end('not found');
});

function listen() {
  return new Promise((resolve) => server.listen(0, '127.0.0.1', () => resolve(server.address().port)));
}
function resetState() {
  serverRules = [];
  postCalls = [];
  failNextPost = 0;
  quarantineAtPost = null;
  try { fs.rmSync(quarantinePath, { force: true }); } catch (e) { /* ignore */ }
  try { fs.rmSync(quarantinePath + '.bak', { force: true }); } catch (e) { /* ignore */ }
}
function writeQuarantine(blocked) {
  fs.writeFileSync(quarantinePath, JSON.stringify({ version: 1, updatedAt: new Date().toISOString(), blocked }, null, 2), 'utf8');
}
function readQuarantineFile() {
  return JSON.parse(fs.readFileSync(quarantinePath, 'utf8'));
}
function noTempLeftovers() {
  const items = fs.readdirSync(dataDir);
  const leftovers = items.filter((n) => n.includes('.tmp') || n.includes('.bak.'));
  assert.deepStrictEqual(leftovers, [], 'no deben quedar temporales/backups en data');
}

(async () => {
  const port = await listen();
  const envFile = path.join(configDir, '.env');
  fs.writeFileSync(envFile, [
    'AGH_HOST=127.0.0.1',
    `AGH_PORT=${port}`,
    'ADGUARD_PASSWORD=S3cretPass!2026',
    'AI_MODE=off',
    'AI_BLOCK_TTL_HOURS=168',
    'AI_MAX_BLOCK_RULES=50'
  ].join('\r\n') + '\r\n', 'utf8');
  process.env.FORTRESS_DIR = base;
  process.env.AGH_HOST = '127.0.0.1';
  process.env.AGH_PORT = String(port);
  process.env.ADGUARD_PASSWORD = 'S3cretPass!2026';
  process.env.AI_MODE = 'off';

  const guard = require(path.join(repo, 'scripts', 'ai_dns_guard.js'));
  const results = [];
  const ok = (label, cond) => { assert.ok(cond, label); results.push('OK ' + label); };
  const eq = (label, a, b) => { assert.strictEqual(a, b, label); results.push('OK ' + label + '=' + a); };

  // A. Validacion RFC y PSL
  eq('psl_loaded', guard.loadPublicSuffixRules().loaded, true);
  eq('psl_com_ar', guard.extractApexLabel('a.b.empresa.com.ar'), 'empresa');
  eq('psl_exception_www_ck', guard.extractApexLabel('www.ck'), 'www');
  eq('psl_wildcard_ck', guard.extractApexLabel('a.b.ck'), 'a');
  eq('psl_co_uk', guard.extractApexLabel('cdn.servicio.co.uk'), 'servicio');
  eq('psl_unknown_tld', guard.extractApexLabel('panel.example.zzz'), 'example');
  for (const bad of ['mal_nombre.com', '-inicio.com', 'final-.com', 'a..com', '192.168.1.1', 'ejemplo.123', 'sin-punto', ' a.com', 'a.com ', 'x'.repeat(64) + '.com', ('a'.repeat(50) + '.').repeat(5) + 'com']) {
    eq('invalid_' + bad.slice(0, 12).replace(/[^a-z0-9]/gi, '_'), guard.isSafeDomainName(bad), false);
  }
  for (const good of ['panel.ejemplo.com', 'a--b.example.com', 'xn--bcher-kva.example', 'Sub.Dominio.IO']) {
    eq('valid_' + good, guard.isSafeDomainName(good), true);
  }
  const red = guard.redactDomain('secreto-muy-privado.ejemplo.com');
  ok('redact_no_domain', !red.includes('secreto') && !red.includes('ejemplo') && !/tld=/i.test(red));
  ok('log_no_domain', !guard.formatDomainForLog('secreto-muy-privado.ejemplo.com').includes('secreto'));

  // B. blockDomain rechaza invalidos sin tocar AdGuard
  resetState();
  eq('block_invalid_ip', await guard.blockDomain('192.168.1.1', 'test'), false);
  eq('block_invalid_underscore', await guard.blockDomain('mal_nombre.com', 'test'), false);
  eq('block_invalid_no_http_calls', postCalls.length, 0);

  // C. blockDomain exito: set_rules antes de guardar cuarentena
  resetState();
  eq('block_ok', await guard.blockDomain('malicioso.ejemplo.com', 'test'), true);
  eq('block_post_count', postCalls.length, 1);
  assert.deepStrictEqual(serverRules, ['||malicioso.ejemplo.com^']);
  const q1 = readQuarantineFile();
  ok('block_quarantine_saved', Boolean(q1.blocked['malicioso.ejemplo.com']));
  eq('block_no_temp', noTempLeftovers() || true, true);

  // D. blockDomain con fallo de guardado: rollback de reglas y false
  resetState();
  const realRename = fs.renameSync;
  const realCopy = fs.copyFileSync;
  fs.renameSync = function (src, dst) { if (String(dst).includes('ai_quarantine.json')) throw new Error('simulado rename'); return realRename.apply(fs, arguments); };
  fs.copyFileSync = function (src, dst) { if (String(dst).includes('ai_quarantine.json')) throw new Error('simulado copy'); return realCopy.apply(fs, arguments); };
  let blockFailRes;
  try {
    blockFailRes = await guard.blockDomain('fallo-guardado.ejemplo.com', 'test');
  } finally {
    fs.renameSync = realRename;
    fs.copyFileSync = realCopy;
  }
  eq('block_save_fail_returns_false', blockFailRes, false);
  eq('block_save_fail_rollback_posts', postCalls.length, 2);
  assert.deepStrictEqual(postCalls[0].rules, ['||fallo-guardado.ejemplo.com^']);
  assert.deepStrictEqual(postCalls[1].rules, []);
  assert.deepStrictEqual(serverRules, []);
  ok('block_save_fail_no_quarantine', !fs.existsSync(quarantinePath));
  noTempLeftovers();
  results.push('OK block_save_fail_no_temp');

  // E. syncQuarantineExpiry: fallo set_rules no guarda cuarentena modificada
  resetState();
  const expiredMeta = { addedAt: new Date(Date.now() - 10 * 86400000).toISOString(), expiresAt: Date.now() - 1000, reason: 'test' };
  writeQuarantine({ 'expirado.ejemplo.com': expiredMeta, 'vigente.ejemplo.com': { addedAt: new Date().toISOString(), expiresAt: Date.now() + 86400000, reason: 'test' } });
  serverRules = ['||expirado.ejemplo.com^', '||vigente.ejemplo.com^'];
  failNextPost = 1;
  let syncRejected = false;
  try { await guard.syncQuarantineExpiry(); } catch (e) { syncRejected = true; }
  ok('sync_set_rules_fail_throws', syncRejected);
  const qAfterFail = readQuarantineFile();
  ok('sync_set_rules_fail_quarantine_unchanged', Boolean(qAfterFail.blocked['expirado.ejemplo.com']));
  eq('sync_set_rules_fail_one_post', postCalls.length, 1);

  // F. syncQuarantineExpiry exito: POST antes de guardar; cuarentena expirada eliminada
  resetState();
  writeQuarantine({ 'expirado.ejemplo.com': expiredMeta, 'vigente.ejemplo.com': { addedAt: new Date().toISOString(), expiresAt: Date.now() + 86400000, reason: 'test' } });
  serverRules = ['||expirado.ejemplo.com^', '||vigente.ejemplo.com^'];
  await guard.syncQuarantineExpiry();
  eq('sync_ok_one_post', postCalls.length, 1);
  ok('sync_ok_post_before_save', postCalls[0].qSnapshot !== null && postCalls[0].qSnapshot.includes('expirado.ejemplo.com'));
  const qAfterOk = readQuarantineFile();
  ok('sync_ok_removed_expired', !qAfterOk.blocked['expirado.ejemplo.com'] && Boolean(qAfterOk.blocked['vigente.ejemplo.com']));
  assert.deepStrictEqual(serverRules, ['||vigente.ejemplo.com^']);
  results.push('OK sync_ok_rules_updated');

  // G. syncQuarantineExpiry: fallo guardando tras set_rules -> rollback de reglas
  resetState();
  writeQuarantine({ 'expirado.ejemplo.com': expiredMeta });
  serverRules = ['||expirado.ejemplo.com^'];
  fs.renameSync = function (src, dst) { if (String(dst).includes('ai_quarantine.json')) throw new Error('simulado rename'); return realRename.apply(fs, arguments); };
  fs.copyFileSync = function (src, dst) { if (String(dst).includes('ai_quarantine.json')) throw new Error('simulado copy'); return realCopy.apply(fs, arguments); };
  let syncSaveRejected = false;
  try { await guard.syncQuarantineExpiry(); } catch (e) { syncSaveRejected = true; }
  finally { fs.renameSync = realRename; fs.copyFileSync = realCopy; }
  ok('sync_save_fail_throws', syncSaveRejected);
  eq('sync_save_fail_two_posts', postCalls.length, 2);
  assert.deepStrictEqual(postCalls[1].rules, ['||expirado.ejemplo.com^']);
  assert.deepStrictEqual(serverRules, ['||expirado.ejemplo.com^']);
  ok('sync_save_fail_quarantine_kept', Boolean(readQuarantineFile().blocked['expirado.ejemplo.com']));
  noTempLeftovers();
  results.push('OK sync_save_fail_rollback_ok');

  // H. reconciliacion: entrada sin regla se elimina; regla sin entrada no se toca
  resetState();
  writeQuarantine({ 'huerfana.ejemplo.com': { addedAt: new Date().toISOString(), expiresAt: Date.now() + 86400000, reason: 't' } });
  serverRules = ['||manual.ejemplo.com^'];
  await guard.syncQuarantineExpiry();
  eq('reconcile_no_posts', postCalls.length, 0);
  ok('reconcile_orphan_removed', Object.keys(readQuarantineFile().blocked).length === 0);
  assert.deepStrictEqual(serverRules, ['||manual.ejemplo.com^']);
  results.push('OK reconcile_manual_rule_kept');

  // I. unblockDomainCli: invalido -> 2; exito elimina regla y cuarentena; fallo guardado -> rollback
  resetState();
  eq('unblock_invalid_code', await guard.unblockDomainCli('mal_nombre.com'), 2);
  eq('unblock_invalid_no_calls', postCalls.length, 0);
  resetState();
  writeQuarantine({ 'desbloquear.ejemplo.com': { addedAt: new Date().toISOString(), expiresAt: Date.now() + 86400000, reason: 't' } });
  serverRules = ['||desbloquear.ejemplo.com^', '||otra.ejemplo.com^'];
  eq('unblock_ok_code', await guard.unblockDomainCli('desbloquear.ejemplo.com'), 0);
  eq('unblock_ok_one_post', postCalls.length, 1);
  ok('unblock_ok_post_before_save', postCalls[0].qSnapshot !== null && postCalls[0].qSnapshot.includes('desbloquear.ejemplo.com'));
  assert.deepStrictEqual(serverRules, ['||otra.ejemplo.com^']);
  ok('unblock_ok_quarantine_removed', !readQuarantineFile().blocked['desbloquear.ejemplo.com']);
  resetState();
  writeQuarantine({ 'desbloquear.ejemplo.com': { addedAt: new Date().toISOString(), expiresAt: Date.now() + 86400000, reason: 't' } });
  serverRules = ['||desbloquear.ejemplo.com^'];
  fs.renameSync = function (src, dst) { if (String(dst).includes('ai_quarantine.json')) throw new Error('simulado rename'); return realRename.apply(fs, arguments); };
  fs.copyFileSync = function (src, dst) { if (String(dst).includes('ai_quarantine.json')) throw new Error('simulado copy'); return realCopy.apply(fs, arguments); };
  let unblockSaveCode = null;
  try { unblockSaveCode = await guard.unblockDomainCli('desbloquear.ejemplo.com'); }
  finally { fs.renameSync = realRename; fs.copyFileSync = realCopy; }
  eq('unblock_save_fail_code', unblockSaveCode, 1);
  eq('unblock_save_fail_posts', postCalls.length, 2);
  assert.deepStrictEqual(serverRules, ['||desbloquear.ejemplo.com^']);
  ok('unblock_save_fail_quarantine_kept', Boolean(readQuarantineFile().blocked['desbloquear.ejemplo.com']));

  // J. writeFileAtomic: exito sin temporales y error limpio
  resetState();
  const atomicPath = path.join(dataDir, 'atomic.json');
  guard.writeFileAtomic(atomicPath, '{"a":1}');
  eq('atomic_content_ok', fs.readFileSync(atomicPath, 'utf8'), '{"a":1}');
  noTempLeftovers();
  results.push('OK atomic_no_temp');
  fs.renameSync = function (src, dst) { if (String(dst).endsWith('atomic.json') && !String(dst).includes('bak')) throw new Error('simulado rename'); return realRename.apply(fs, arguments); };
  fs.copyFileSync = function (src, dst) { if (String(dst).endsWith('atomic.json')) throw new Error('simulado copy'); return realCopy.apply(fs, arguments); };
  let atomicFailed = false;
  try { guard.writeFileAtomic(atomicPath, '{"a":2}'); } catch (e) { atomicFailed = true; }
  finally { fs.renameSync = realRename; fs.copyFileSync = realCopy; }
  ok('atomic_fail_throws', atomicFailed);
  eq('atomic_fail_preserves_old', fs.readFileSync(atomicPath, 'utf8'), '{"a":1}');
  noTempLeftovers();
  results.push('OK atomic_fail_preserves_old_no_temp');

  // K. CLI --unblock sin credenciales devuelve 1 (sin tocar AdGuard)
  resetState();
  const cliMissing = spawnSync(process.execPath, [path.join(repo, 'scripts', 'ai_dns_guard.js'), '--unblock', 'valido.ejemplo.com'], {
    env: { ...process.env, FORTRESS_DIR: base, ADGUARD_PASSWORD: '', ENV_FILE: path.join(base, 'noexiste.env'), AGH_PORT: String(port) },
    encoding: 'utf8',
    timeout: 15000
  });
  eq('cli_missing_password_code', cliMissing.status, 1);
  eq('cli_missing_password_no_calls', postCalls.length, 0);
  const cliInvalid = spawnSync(process.execPath, [path.join(repo, 'scripts', 'ai_dns_guard.js'), '--unblock', 'mal_nombre.com'], {
    env: { ...process.env, FORTRESS_DIR: base, ADGUARD_PASSWORD: 'S3cretPass!2026', ENV_FILE: envFile, AGH_PORT: String(port) },
    encoding: 'utf8',
    timeout: 15000
  });
  eq('cli_invalid_domain_code', cliInvalid.status, 2);

  // L. B13 (Fase 4b): filtro de nombres Decoy exige dominio base del pool real
  ok('decoy_pool_detected', guard.isDecoyDomain('d0123456789.mit.edu'));
  ok('decoy_pattern_not_normal', !guard.isDecoyDomain('dominio.mit.edu') && !guard.isDecoyDomain('d012345678.mit.edu'));
  ok('decoy_evil_prefix_rejected', !guard.isDecoyDomain('d0123456789.evil.example'));
  ok('decoy_non_pool_rejected', !guard.isDecoyDomain('d0123456789.example.com'));

  // M. B14: cuarentena corrupta usa respaldo .bak; sin respaldo lanza error y no se sobrescribe
  resetState();
  guard.saveQuarantine({ 'respaldo.ejemplo.com': { addedAt: new Date().toISOString(), expiresAt: Date.now() + 86400000, reason: 't' } });
  fs.writeFileSync(quarantinePath, '{corrupto', 'utf8');
  const recoveredQ = guard.loadQuarantine();
  ok('quarantine_corrupt_recovers_backup', Boolean(recoveredQ['respaldo.ejemplo.com']));
  fs.rmSync(quarantinePath + '.bak', { force: true });
  let corruptThrew = false;
  try { guard.loadQuarantine(); } catch (e) { corruptThrew = true; }
  ok('quarantine_corrupt_no_backup_throws', corruptThrew);
  eq('quarantine_corrupt_file_kept', fs.readFileSync(quarantinePath, 'utf8'), '{corrupto');
  resetState();

  results.forEach((r) => console.log(r));
  console.log('ALL_AI_GUARD_TESTS_OK');
  server.close();
  fs.rmSync(base, { recursive: true, force: true });
})().catch((e) => {
  console.error('AI_GUARD_TEST_ERROR: ' + (e && e.stack || e));
  try { server.close(); } catch (err) { /* ignore */ }
  try { fs.rmSync(base, { recursive: true, force: true }); } catch (err) { /* ignore */ }
  process.exit(1);
});
