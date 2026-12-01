// Tests unitarios del centinela (sin red, sin admin, sin credenciales).
// Se ejecutan con: node --test tests/

const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const assert = require('node:assert');

const guard = require('../scripts/ai_dns_guard.js');
const bridge = require('../scripts/doh-tor-bridge.js');
const probe = require('../scripts/dns-probe.js');
const { buildGeneratedConfig } = require('../tools/generate_config.js');
const { buildMasterFortressConfig } = require('../tools/build_master_fortress.js');

test('AI_MODE por defecto es aggregate (privacidad primero)', () => {
  assert.strictEqual(guard.AI_MODE, 'aggregate');
});

test('entropia de Shannon distingue dominio normal de cadena aleatoria', () => {
  assert.ok(guard.calculateEntropy('google') < 3.0);
  assert.ok(guard.calculateEntropy('q7w2e9r4t1y6u3i8o5p0') > 3.5);
  assert.strictEqual(guard.calculateEntropy(''), 0);
});

test('extraccion de apex en dominios de dos niveles', () => {
  assert.strictEqual(guard.extractApexLabel('cdn.example.com'), 'example');
  assert.strictEqual(guard.extractApexLabel('mail.empresa.com.es'), 'empresa');
  assert.strictEqual(guard.extractApexLabel('localhost'), 'localhost');
});

test('deteccion de beaconing con intervalos perfectos', () => {
  const base = 1700000000000;
  const times = [0, 1, 2, 3].map((i) => base + i * 10000);
  const beacon = guard.detectBeaconing(times);
  assert.ok(beacon, 'deberia detectar periodos de 10s');
  assert.ok(Math.abs(beacon.avg - 10) < 0.01);
  assert.ok(beacon.stddev < 0.01);
});

test('sin periodicidad no hay falso positivo de beaconing', () => {
  const base = 1700000000000;
  const times = [base, base + 5000, base + 55000, base + 200000];
  assert.strictEqual(guard.detectBeaconing(times), null);
});

test('menos de tres muestras no dispara beaconing', () => {
  assert.strictEqual(guard.detectBeaconing([1, 2]), null);
});

test('la redaccion no filtra el dominio original', () => {
  const out = guard.redactDomain('secreto-muy-privado.example.com');
  assert.ok(!out.includes('secreto'), 'no debe contener la etiqueta original');
  assert.ok(!out.includes('secreto-muy-privado'));
  assert.match(out, /^sha256:[0-9a-f]{20}/);
  assert.match(out, /tld=com/);
});

test('la redaccion es estable para el mismo dominio', () => {
  const a = guard.redactDomain('uno.example.com');
  const b = guard.redactDomain('uno.example.com');
  assert.strictEqual(a, b);
});

test('la redaccion cambia entre dominios distintos', () => {
  assert.notStrictEqual(
    guard.redactDomain('uno.example.com'),
    guard.redactDomain('dos.example.com'),
  );
});

test('heuristica local: cadena DGA larga se marca maliciosa', () => {
  const dga = 'q7w2e9r4t1y6u3i8o5p0a7s2d9f4g';
  assert.strictEqual(guard.heuristicVerdict(dga, guard.calculateEntropy(dga)), 'MALICIOUS');
});

test('heuristica local: dominios legitimos no se marcan', () => {
  for (const safe of ['google', 'wikipedia', 'microsoft', 'bancosantander']) {
    assert.strictEqual(
      guard.heuristicVerdict(safe, guard.calculateEntropy(safe)),
      'SAFE',
      `${safe} no deberia marcarse`,
    );
  }
});

test('allowlist reconoce subdominios de plataformas conocidas', () => {
  assert.strictEqual(guard.isKnownBenign('api.github.com'), true);
  assert.strictEqual(guard.isKnownBenign('algo.raro.example'), false);
});

test('isPlaceholderSecret detecta credenciales de plantilla y vacias', () => {
  assert.strictEqual(guard.isPlaceholderSecret(''), true);
  assert.strictEqual(guard.isPlaceholderSecret('   '), true);
  assert.strictEqual(guard.isPlaceholderSecret('cambia_esto'), true);
  assert.strictEqual(guard.isPlaceholderSecret('__YOUR_PASSWORD__'), true);
  assert.strictEqual(guard.isPlaceholderSecret('your_api_key_here'), true);
  assert.strictEqual(guard.isPlaceholderSecret('S3cr3t!Real#2026'), false);
});

test('recordDomainTimestamp evita duplicar la misma marca temporal en escaneos sucesivos', () => {
  const map = new Map();
  const ts = 1700000012345;
  guard.recordDomainTimestamp(map, 'panel.sospechoso.example', ts);
  guard.recordDomainTimestamp(map, 'panel.sospechoso.example', ts);
  guard.recordDomainTimestamp(map, 'panel.sospechoso.example', ts);
  const times = map.get('panel.sospechoso.example');
  assert.strictEqual(times.length, 1);
  assert.strictEqual(guard.detectBeaconing(times), null);
});

test('doh-tor-bridge: encodeSocksHost y makeServfail cumplen RFC 1928 / RFC 1035', () => {
  assert.strictEqual(bridge.isLoopback('127.0.0.1'), true);
  assert.strictEqual(bridge.isLoopback('::1'), true);
  assert.strictEqual(bridge.isLoopback('0.0.0.0'), false);

  const ipv4Buf = bridge.encodeSocksHost('9.9.9.9');
  assert.deepStrictEqual(Array.from(ipv4Buf), [0x01, 9, 9, 9, 9]);
  assert.throws(() => bridge.encodeSocksHost('2001:4860:4860::8888'), /IPv6/);

  const built = probe.buildQuery('example.com', true);
  assert.ok(built.packet.length > 12);
  const servfail = bridge.makeServfail(built.packet);
  const parsed = probe.parseResponse(servfail);
  assert.strictEqual(parsed.id, built.id);
  assert.strictEqual(parsed.rcode, 2);
  assert.strictEqual(parsed.an, 0);
});

test('dns-probe: buildQuery activa EDNS0 DO cuando se pide DNSSEC', () => {
  const plain = probe.buildQuery('example.com', false);
  const withDo = probe.buildQuery('example.com', true);
  assert.strictEqual(plain.packet.readUInt16BE(10), 0);
  assert.strictEqual(withDo.packet.readUInt16BE(10), 1);
  assert.ok(withDo.packet.length > plain.packet.length);
});

test('doh-tor-bridge: normalizeDnsResponseId restaura el Transaction ID de la consulta', () => {
  const query = probe.buildQuery('example.com', false);
  const fakeResponse = Buffer.from(query.packet);
  fakeResponse.writeUInt16BE(0, 0); // RFC 8484 permite ID 0 en respuestas DoH cacheadas
  const normalized = bridge.normalizeDnsResponseId(query.packet, fakeResponse);
  assert.strictEqual(normalized.readUInt16BE(0), query.id);
});

test('doh-tor-bridge: timeout de sesion no dispara unhandledRejection huerfano', async () => {
  const unhandled = [];
  const onUnhandled = (err) => unhandled.push(err);
  process.on('unhandledRejection', onUnhandled);
  try {
    await assert.rejects(
      bridge.getOrCreateSession(
        {
          host: '192.0.2.1',
          port: 443,
          path: '/dns-query',
          sni: 'dns.quad9.net',
          raw: 'https://192.0.2.1/dns-query'
        },
        1
      )
    );
    bridge.closeAllSessions();
    await new Promise((r) => setTimeout(r, 60));
    assert.strictEqual(unhandled.length, 0, 'No debe producirse unhandledRejection en segundo plano');
  } finally {
    bridge.closeAllSessions();
    process.removeListener('unhandledRejection', onUnhandled);
  }
});

test('tools: generate_config y build_master_fortress generan YAML sin secciones duplicadas ni fugas', () => {
  const templatePath = path.join(__dirname, '..', 'config', 'AdGuardHome.template.yaml');
  const templateText = fs.readFileSync(templatePath, 'utf8');

  // Simula tambien el orden alfabetico con clients: al principio que escribe AdGuard Home
  const reorderedInput = 'clients:\n  runtime_sources:\n    whois: true\n  persistent: []\n\n' + templateText;

  for (const out of [
    buildGeneratedConfig(templateText),
    buildGeneratedConfig(reorderedInput),
    buildMasterFortressConfig(templateText, 'C:\\AdGuardHome', '192.168.1.50'),
    buildMasterFortressConfig(reorderedInput, 'C:\\AdGuardHome', '192.168.1.50')
  ]) {
    const topKeys = [];
    for (const line of out.split(/\r?\n/)) {
      const m = line.match(/^([A-Za-z0-9_]+):(?:\s.*)?$/);
      if (m) topKeys.push(m[1]);
    }
    const uniqueKeys = new Set(topKeys);
    assert.strictEqual(
      topKeys.length,
      uniqueKeys.size,
      `Claves YAML de nivel superior duplicadas: ${topKeys.join(', ')}`
    );
    assert.ok(out.includes('127.0.0.1:5336'), 'debe incluir el puente local 5336');
    assert.ok(out.includes('[/onion/]127.0.0.1:5350'), 'debe incluir el resolutor .onion 5350');
    assert.ok(out.includes('fallback_dns: []'), 'debe mantener fallback_dns vacio (fail-closed)');
  }
});
