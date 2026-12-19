'use strict';
const fs = require('fs');
const path = require('path');
const root = path.resolve(__dirname, '..', '..');
const rules = fs.readFileSync(path.join(root, 'config', 'local.rules'), 'utf8').split(/\r?\n/);
const tpl = fs.readFileSync(path.join(root, 'config', 'snort.conf.template'), 'utf8');

function ruleForSid(sid) {
  const line = rules.find((l) => l.includes(`sid:${sid};`));
  if (!line) throw new Error(`falta SID ${sid}`);
  return line;
}
function excluded(value) {
  const m = /!\[([^\]]+)\]/.exec(value);
  if (!m) return null;
  return m[1].split(',').map((s) => s.trim());
}
function assertOk(cond, msg) { if (!cond) throw new Error(msg); }

// Modelo de evaluacion de exclusiones: replica el sentido de ![lista] en Snort.
function matchesExclusion(addr, list) { return list.includes(addr); }

assertOk(/ipvar HOME_NET \[[^\]]*::1\/128/.test(tpl), 'HOME_NET debe incluir ::1/128');
assertOk(/ipvar HOME_NET \[[^\]]*fe80::\/10/.test(tpl), 'HOME_NET debe incluir fe80::/10');

for (const sid of ['1000050', '1000051']) {
  const rule = ruleForSid(sid);
  const dest = rule.split('->')[1].split('(')[0].trim();
  const list = excluded(dest);
  assertOk(list, `SID ${sid} sin lista de exclusion en destino`);
  assertOk(list.includes('127.0.0.1'), `SID ${sid} no excluye 127.0.0.1`);
  assertOk(list.includes('::1'), `SID ${sid} no excluye ::1`);
  assertOk(matchesExclusion('::1', list), `SID ${sid} seguiria marcando trafico a ::1`);
  assertOk(matchesExclusion('127.0.0.1', list), `SID ${sid} seguiria marcando trafico a 127.0.0.1`);
  assertOk(!matchesExclusion('8.8.8.8', list), `SID ${sid} dejaria de marcar fuga externa`);
}
const r81 = ruleForSid('1000081');
const src = r81.split('->')[0].replace(/^alert\s+tcp\s+/, '').trim();
const list81 = excluded(src);
assertOk(list81, 'SID 1000081 sin lista de exclusion en origen');
assertOk(list81.includes('127.0.0.1') && list81.includes('::1'), 'SID 1000081 no excluye ambos loopbacks');
assertOk(matchesExclusion('::1', list81), 'SID 1000081 seguiria marcando acceso desde ::1');
assertOk(!matchesExclusion('2001:db8::5', list81), 'SID 1000081 dejaria de marcar acceso externo');

console.log('OK b12_loopback_exclusions_ipv4_ipv6');
console.log('ALL_PHASE4B_RULES_OK');
