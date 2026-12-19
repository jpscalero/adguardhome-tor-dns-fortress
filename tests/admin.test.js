// Tests que requieren una shell de Windows elevada (Administrador).
// Se ejecutan aparte con: npm run test:admin
// npm test (shell estandar, no elevada) no incluye este archivo.

const path = require('node:path');
const { spawnSync } = require('node:child_process');
const test = require('node:test');
const assert = require('node:assert');

function runFixture(file, timeout = 120000) {
  const fixture = path.join(__dirname, 'fixtures', file);
  return spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', fixture], { encoding: 'utf8', timeout });
}

test('admin: simulacion PowerShell health (CRLF .env, mutex SYSTEM/S4U y curl)', { skip: process.platform !== 'win32' }, () => {
  const r = runFixture('health_simulation.ps1', 60000);
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_HEALTH_SIMULATION_TESTS_OK/);
});

test('admin: simulacion PowerShell ACL repair-system (SYSTEM/Admins y herencia)', { skip: process.platform !== 'win32' }, () => {
  const r = runFixture('acl_simulation.ps1', 90000);
  assert.strictEqual(r.status, 0, 'test:admin requiere shell elevada (Administrador). ' + (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_ACL_TESTS_OK/);
  assert.ok(!/SKIP_ACL_NOT_ADMIN/.test(r.stdout || ''), 'sin Admin la simulacion ACL debe fallar (exit 3), no pasar como SKIP');
});

test('admin: A3 aplica ACL real de C:\\Snort por ambitos y verifica sin Modify en bin/scripts SYSTEM', { skip: process.platform !== 'win32' }, () => {
  const r = runFixture('fase4b_acl_real.ps1', 120000);
  assert.strictEqual(r.status, 0, 'test:admin requiere shell elevada (Administrador). ' + (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_PHASE4B_ACL_REAL_OK/);
});
