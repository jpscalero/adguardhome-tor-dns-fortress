// Tests unitarios del centinela (sin red, sin admin, sin credenciales).
// Se ejecutan con: node --test tests/

const fs = require('node:fs');
const net = require('node:net');
const path = require('node:path');
const test = require('node:test');
const assert = require('node:assert');

const guard = require('../scripts/ai_dns_guard.js');
const decoy = require('../scripts/decoy_dns.js');
const bridge = require('../scripts/doh-tor-bridge.js');
const probe = require('../scripts/dns-probe.js');
const { validateMermaidBlock, scanMarkdownFiles } = require('../tools/check-mermaid.js');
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
    assert.ok(out.includes('hostsfile_enabled: false'), 'debe desactivar hostsfile_enabled');
    assert.ok(out.includes('handle_ddr: false'), 'debe desactivar handle_ddr');
  }
});

test('doh-tor-bridge: padDnsQuery aplica RFC 8467 en bloques de 128B y es idempotente', () => {
  const plain = probe.buildQuery('example.com', false).packet;
  const paddedPlain = bridge.padDnsQuery(plain, 128);
  assert.strictEqual(paddedPlain.length % 128, 0);
  assert.strictEqual(paddedPlain.readUInt16BE(0), plain.readUInt16BE(0));
  assert.strictEqual(paddedPlain.readUInt16BE(10), 1);

  const withDo = probe.buildQuery('example.com', true).packet;
  const paddedDo = bridge.padDnsQuery(withDo, 128);
  assert.strictEqual(paddedDo.length % 128, 0);
  assert.strictEqual(paddedDo.readUInt16BE(10), 1);
  // Conserva flags DO (byte 0x80 en TTL de OPT RR)
  const doOptOffset = paddedDo.indexOf(Buffer.from([0x00, 0x00, 0x29]));
  assert.ok(doOptOffset >= 12);
  assert.strictEqual((paddedDo[doOptOffset + 7] & 0x80), 0x80);

  // Idempotente si ya contiene padding
  assert.deepStrictEqual(bridge.padDnsQuery(paddedDo, 128), paddedDo);
  // Desactivado con blockSize=0
  assert.strictEqual(bridge.padDnsQuery(plain, 0), plain);
});

test('doh-tor-bridge: buildSocksIsolationAuth rota por ventana y socksConnect soporta RFC 1929 y fallback 0x00', async () => {
  const seed = Buffer.from('0123456789abcdef0123456789abcdef', 'hex');
  const a1 = bridge.buildSocksIsolationAuth('9.9.9.9', 1000, 600000, seed);
  const a2 = bridge.buildSocksIsolationAuth('9.9.9.9', 1000 + 600000, 600000, seed);
  const b1 = bridge.buildSocksIsolationAuth('1.1.1.1', 1000, 600000, seed);
  assert.ok(a1 && a1.username.startsWith('fg-9.9.9.9'));
  assert.notStrictEqual(a1.bucket, a2.bucket);
  assert.notStrictEqual(a1.password, a2.password);
  assert.notStrictEqual(a1.password, b1.password);
  assert.strictEqual(bridge.buildSocksIsolationAuth('9.9.9.9', 1000, 0, seed), null);

  async function runMockSocks(acceptAuthMethod) {
    let seenMethodList = [];
    let seenAuthCreds = null;
    const srv = net.createServer((sock) => {
      let step = 'greeting';
      sock.on('data', (chunk) => {
        if (step === 'greeting') {
          seenMethodList = Array.from(chunk.subarray(2, 2 + chunk[1]));
          sock.write(Buffer.from([0x05, acceptAuthMethod]));
          step = acceptAuthMethod === 0x02 ? 'auth' : 'connect';
        } else if (step === 'auth') {
          const uLen = chunk[1];
          const u = chunk.subarray(2, 2 + uLen).toString('utf8');
          const pLen = chunk[2 + uLen];
          const p = chunk.subarray(3 + uLen, 3 + uLen + pLen).toString('utf8');
          seenAuthCreds = { u, p };
          sock.write(Buffer.from([0x01, 0x00]));
          step = 'connect';
        } else if (step === 'connect') {
          sock.write(Buffer.from([0x05, 0x00, 0x00, 0x01, 127, 0, 0, 1, 0x01, 0xbb]));
        }
      });
    });
    await new Promise((res) => srv.listen(0, '127.0.0.1', res));
    const port = srv.address().port;
    try {
      const sock = await bridge.socksConnect('9.9.9.9', 443, 3000, null, a1, { host: '127.0.0.1', port });
      sock.destroy();
    } finally {
      await new Promise((res) => srv.close(res));
    }
    return { seenMethodList, seenAuthCreds };
  }

  const rAuth = await runMockSocks(0x02);
  assert.deepStrictEqual(rAuth.seenMethodList, [0x02, 0x00]);
  assert.deepStrictEqual(rAuth.seenAuthCreds, { u: a1.username, p: a1.password });

  const rFallback = await runMockSocks(0x00);
  assert.deepStrictEqual(rFallback.seenMethodList, [0x02, 0x00]);
  assert.strictEqual(rFallback.seenAuthCreds, null);
});

test('ai_dns_guard: AI_USE_TOR activo por defecto, tramas SOCKS5 correctas y resolveEnvSecret seguro', () => {
  assert.strictEqual(guard.AI_USE_TOR, true);
  assert.strictEqual(guard.resolveEnvSecret('plain-secret'), 'plain-secret');
  assert.strictEqual(guard.resolveEnvSecret(''), '');

  const frames = guard.buildTorSocksFrames('generativelanguage.googleapis.com', 443, 'ai-guard', 'tok123');
  assert.deepStrictEqual(Array.from(frames.greeting), [0x05, 0x02, 0x02, 0x00]);
  assert.strictEqual(frames.auth[0], 0x01);
  assert.strictEqual(frames.connect[3], 0x03); // ATYP domain
  assert.strictEqual(frames.connect.readUInt16BE(frames.connect.length - 2), 443);
});

test('tools/check-mermaid: acepta todos los diagramas del repo y rechaza aristas con [//...]', () => {
  const report = scanMarkdownFiles(path.resolve(__dirname, '..'));
  assert.ok(report.blockCount >= 4);
  assert.deepStrictEqual(report.failures, []);

  const badIssues = validateMermaidBlock('flowchart TD\n  AGH -->|Consultas [//onion//]| OnionDNS\n');
  assert.ok(badIssues.length > 0);
});

test('ai_dns_guard: cache HMAC oculta dominios en claro y respeta caducidad TTL', () => {
  const cache = new Map();
  const hk = guard.markChecked('secreto.ejemplo.com', cache, 1000, 'sal-test');
  assert.match(hk, /^hmac:[0-9a-f]{24}$/);
  assert.ok(!hk.includes('secreto'));
  assert.strictEqual(guard.hasChecked('secreto.ejemplo.com', cache, 1500, 1000, 'sal-test'), true);
  assert.strictEqual(guard.hasChecked('secreto.ejemplo.com', cache, 2500, 1000, 'sal-test'), false);
});

test('ai_dns_guard: pruneExpiredQuarantine expira bloqueos IA sin tocar reglas manuales', () => {
  const q = {
    'viejo.malicioso.example': { addedAt: '2026-01-01T00:00:00Z', expiresAt: 1000, reason: 'DGA' },
    'reciente.malicioso.example': { addedAt: '2026-01-02T00:00:00Z', expiresAt: 9999999999999, reason: 'C2' }
  };
  const rules = [
    '||use-application-dns.net^$dnsrewrite=NXDOMAIN',
    '||viejo.malicioso.example^',
    '||reciente.malicioso.example^'
  ];
  const res = guard.pruneExpiredQuarantine(q, rules, 5000, 500);
  assert.strictEqual(res.changedRules, true);
  assert.deepStrictEqual(res.prunedDomains, ['viejo.malicioso.example']);
  assert.ok(!res.rules.includes('||viejo.malicioso.example^'));
  assert.ok(res.rules.includes('||reciente.malicioso.example^'));
  assert.ok(res.rules.includes('||use-application-dns.net^$dnsrewrite=NXDOMAIN'));
});

test('decoy_dns: CSPRNG pickRandomDomain y pickRealisticDelayMs respetan rango acotado', () => {
  for (let i = 0; i < 20; i++) {
    const dom = decoy.pickRandomDomain();
    assert.ok(typeof dom === 'string' && dom.includes('.'));
    const d = decoy.pickRealisticDelayMs(20000, 55000);
    assert.ok(d >= 20000 && d <= 55000, `delay fuera de rango: ${d}`);
  }
});

test('instalador y docker fijan AdGuard Home v1.0.0 con verificacion SHA-256', () => {
  const root = path.resolve(__dirname, '..');
  const compose = fs.readFileSync(path.join(root, 'docker', 'docker-compose.yml'), 'utf8');
  assert.match(compose, /image:\s*adguard\/adguardhome:v1\.0\.0\b/);

  const bootstrap = fs.readFileSync(path.join(root, 'scripts', 'bootstrap-adguard-home.ps1'), 'utf8');
  assert.match(bootstrap, /\$PinnedVersion\s*=\s*'v1\.0\.0'/);
  assert.match(bootstrap, /538f3863db11a054087e8b31eb7417a2c4b09a4cb689e29d59a49105dad45521/);

  const installerCmd = fs.readFileSync(path.join(root, 'INSTALAR.cmd'), 'utf8');
  assert.match(installerCmd, /bootstrap-adguard-home\.ps1/);
  assert.match(installerCmd, /AdGuardHome_Fortress_Failsafe/);

  const installPs1 = fs.readFileSync(path.join(root, 'scripts', 'install_fortress.ps1'), 'utf8');
  assert.match(installPs1, /Start-ScheduledTask -TaskName "AdGuardHome_Fortress_Failsafe"/);

  const testPs1 = fs.readFileSync(path.join(root, 'scripts', 'test_fortress.ps1'), 'utf8');
  assert.match(testPs1, /267011/);
});

test('snort IDS: plantillas, reglas, watcher, verificador y reversion cumplen invariantes', () => {
  const root = path.resolve(__dirname, '..');
  const snortConf = fs.readFileSync(path.join(root, 'config', 'snort.conf.template'), 'utf8');
  assert.match(snortConf, /ipvar HOME_NET \[__HOME_NET__,127\.0\.0\.1\/32,224\.0\.0\.0\/4\]/);
  assert.match(snortConf, /config checksum_mode:\s*none/);
  assert.match(snortConf, /include \$RULE_PATH\/local\.rules/);

  const rulesRaw = fs.readFileSync(path.join(root, 'config', 'local.rules'), 'utf8');
  const ruleLines = rulesRaw
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter((l) => l.length > 0 && !l.startsWith('#'));
  assert.ok(ruleLines.length >= 50, 'debe incluir el conjunto ampliado de reglas locales');
  for (const sid of ['1000090', '1000095', '1000103', '1000110', '1000112']) {
    assert.ok(ruleLines.some((l) => l.includes(`sid:${sid};`)), `falta la regla nueva SID ${sid}`);
  }
  for (const rule of ruleLines) {
    assert.match(rule, /^alert\s+(tcp|udp|icmp)\s+/, `regla en una linea esperada: ${rule}`);
    const sidMatch = rule.match(/\bsid:(\d+);/);
    assert.ok(sidMatch && Number(sidMatch[1]) > 1000000, `SID > 1000000 requerido: ${rule}`);
    assert.ok(!rule.includes('192.168.'), 'no debe contener IPs privadas fijas; usa $HOME_NET/$LOCAL_IP/$GATEWAY_IP');
  }

  const watchdog = fs.readFileSync(path.join(root, 'scripts', 'watchdog.ps1'), 'utf8');
  assert.match(watchdog, /SnortIDS/);
  assert.match(watchdog, /snort-notify\.ps1/);

  for (const rel of [
    'COMPROBAR_SNORT.cmd',
    'GESTOR_SNORT.cmd',
    'snort-manager.ps1',
    'verify_snort.ps1',
    'revert_snort.ps1',
    'SNORT_WINDOWS_INTEGRATION.md',
    'scripts/setup-snort.ps1',
    'scripts/snort-notify.ps1',
    'scripts/snort-logrotate.ps1'
  ]) {
    assert.ok(fs.existsSync(path.join(root, rel)), `falta artefacto Snort en repo: ${rel}`);
  }
  const manager = fs.readFileSync(path.join(root, 'snort-manager.ps1'), 'utf8');
  assert.match(manager, /verify_snort\.ps1/);
  assert.match(manager, /snort-logrotate\.ps1/);
  assert.match(manager, /snort-notify\.ps1/);
  assert.match(manager, /informe-snort-/);
  const thresholdAppend = fs.readFileSync(path.join(root, 'extras', 'snort', 'threshold.append'), 'utf8');
  assert.match(thresholdAppend, /sig_id 1000090,/);
  assert.match(thresholdAppend, /sig_id 1000112,/);
});

test('snort-notify: fail-closed por defecto con ViaTor y fallback directo solo opt-in', () => {
  const root = path.resolve(__dirname, '..');
  const notify = fs.readFileSync(path.join(root, 'scripts', 'snort-notify.ps1'), 'utf8');
  assert.match(notify, /StrictTor\s*=\s*'1'/);
  assert.match(notify, /AllowDirectFallback\s*=\s*'0'/);
  assert.match(notify, /SNORT_NTFY_STRICT_TOR=\$StrictTor/);
  assert.match(notify, /SNORT_NTFY_ALLOW_DIRECT_FALLBACK=\$AllowDirectFallback/);
  assert.match(notify, /\$allowDirect\s*=\s*\$false/);
  assert.match(notify, /if \(\$Config\.PSObject\.Properties\['AllowDirectFallback'\][^\n]*\)/);
  assert.match(notify, /if \(-not \$allowDirect\) \{\s*return \[pscustomobject\]@\{ Sent = \$false; Transport = 'tor-failed'/);
  assert.match(notify, /Invoke-NtfyTorPush/);
  assert.match(notify, /--max-time/);
  assert.match(notify, /--proxy-user/);
  assert.match(notify, /Fallback https-direct por fallo Tor/);
  assert.match(notify, /TorBackoffSeconds\s*=\s*60/);

  const envExample = fs.readFileSync(path.join(root, 'config', '.env.example'), 'utf8');
  assert.match(envExample, /SNORT_NTFY_STRICT_TOR=1/);
  assert.match(envExample, /SNORT_NTFY_ALLOW_DIRECT_FALLBACK=0/);
});

test('failsafe-dns: sonda UDP real tolerante con reintentos y verificacion de Tor antes de emergencia', () => {
  const fsSafe = fs.readFileSync(path.join(__dirname, '..', 'scripts', 'failsafe-dns.ps1'), 'utf8');
  assert.match(fsSafe, /TimeoutMs\s*=\s*6500/);
  assert.match(fsSafe, /Test-AdGuardResolves\s+-Attempts\s+\$ProbeAttempts\s+-DelaySeconds\s+\$ProbeDelaySeconds/);
  assert.match(fsSafe, /Test-TcpPortOpen\s+-HostName\s+'127\.0\.0\.1'\s+-Port\s+9050/);
  assert.match(fsSafe, /ReceiveTimeout\s*=\s*\$TimeoutMs/);
  assert.ok(!/la sonda es TCP al puerto 53/.test(fsSafe), 'el comentario obsoleto debe estar corregido');
});

test('snort reglas afinadas: ICMP dsize>512 y pcre acotado para .exe/.ps1/.bat', () => {
  const root = path.resolve(__dirname, '..');
  const raw = fs.readFileSync(path.join(root, 'config', 'local.rules'), 'utf8');
  const extMirror = fs.readFileSync(path.join(root, 'extras', 'snort', 'local.rules'), 'utf8');
  assert.strictEqual(raw, extMirror, 'config/local.rules y extras/snort/local.rules deben ser identicos');
  const lines = raw.split(/\r?\n/);
  const rule = (sid) => lines.find((l) => l.includes(`sid:${sid};`)) || '';
  const r103 = rule('1000103');
  assert.match(r103, /dsize:>512;/);
  assert.ok(!/dsize:>100;/.test(r103), '1000103 no debe usar el umbral viejo >100');
  assert.match(r103, /rev:2;/);
  for (const [sid, ext] of [['1000110', 'exe'], ['1000111', 'ps1'], ['1000112', 'bat']]) {
    const r = rule(sid);
    assert.ok(r.includes(`pcre:"/\\.${ext}([?#]|$)/iU"`), `${sid} debe usar pcre acotado a .${ext}`);
    assert.ok(!r.includes(`content:".${ext}";`), `${sid} no debe usar content suelto`);
    assert.ok(!r.includes('http_uri'), `${sid} no debe depender de http_uri`);
    assert.match(r, /rev:2;/);
  }
});

test('integridad, version 2.2.10 y ausencia de secretos en la linea de comandos', () => {
  const root = path.resolve(__dirname, '..');
  const integrity = fs.readFileSync(path.join(root, 'scripts', 'integrity-check.ps1'), 'utf8');
  assert.match(integrity, /version\s*=\s*'2\.2\.10'/);
  assert.match(integrity, /Get-FileHash|SHA256/i);
  assert.match(integrity, /fortress\.manifest\.json/);

  const pkg = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.version, '2.2.10');
  assert.strictEqual(pkg.scripts.test, 'node --test tests/');
  const compose = fs.readFileSync(path.join(root, 'docker', 'docker-compose.yml'), 'utf8');
  assert.match(compose, /image:\s*fortress-tor:2\.2\.10\b/);
  const changelog = fs.readFileSync(path.join(root, 'CHANGELOG.md'), 'utf8');
  assert.match(changelog, /^## \[2\.2\.10\]/m);

  const instalarTodo = fs.readFileSync(path.join(root, 'scripts', 'instalar-todo.ps1'), 'utf8');
  assert.match(instalarTodo, /New-EphemeralSecretFile/);
  assert.match(instalarTodo, /-InputFile/);
  assert.ok(!/-AdminPassword\b/.test(instalarTodo), 'no debe pasar -AdminPassword por CLI');
  assert.ok(!/-SkipEnvAcl\b/.test(instalarTodo), 'no debe existir -SkipEnvAcl');
  const asistente = fs.readFileSync(path.join(root, 'scripts', 'asistente-adguard.ps1'), 'utf8');
  assert.match(asistente, /PANEL-CREDENCIALES\.txt/);
  assert.match(asistente, /icacls|Set-Acl/i);
});

test('asistente-adguard: PANEL-CREDENCIALES usa $panelSecret tras la ACL y limpia el secreto', () => {
  const root = path.resolve(__dirname, '..');
  const script = fs.readFileSync(path.join(root, 'scripts', 'asistente-adguard.ps1'), 'utf8');
  assert.ok(!/\$Password\b/.test(script), 'no debe quedar ninguna referencia a $Password');
  assert.match(script, /\('Password: \{0\}' -f \$panelSecret\),/);
  const iAcl = script.indexOf('icacls $credFile');
  const iWriteContent = script.indexOf('[System.IO.File]::WriteAllText($credFile, $contenido');
  const iClear = script.indexOf("$panelSecret = ''", iWriteContent);
  assert.ok(iAcl >= 0 && iWriteContent > iAcl, 'la ACL debe aplicarse antes de escribir la contrasena');
  assert.ok(iClear > iWriteContent, 'debe limpiar $panelSecret tras escribir PANEL-CREDENCIALES.txt');
  assert.match(script, /\$LASTEXITCODE -ne 0/);
  assert.match(script, /'\*S-1-5-18:F'/);
  assert.match(script, /'\*S-1-5-32-544:F'/);
  assert.ok(!script.includes('S-1-5-32-519'));

  for (const rel of ['scripts/instalar-todo.ps1', 'scripts/preparar-config-inicial.ps1']) {
    const t = fs.readFileSync(path.join(root, rel), 'utf8');
    assert.match(t, /\$LASTEXITCODE -ne 0/, `${rel} debe comprobar LASTEXITCODE tras icacls`);
    assert.ok(!t.includes('S-1-5-32-519'), `${rel} no debe usar SIDs inexistentes`);
  }
});

test('snort-notify: ACL del .curlcfg con SIDs validos y verificacion de LASTEXITCODE', () => {
  const root = path.resolve(__dirname, '..');
  const script = fs.readFileSync(path.join(root, 'scripts', 'snort-notify.ps1'), 'utf8');
  assert.ok(!script.includes('S-1-5-32-519'), 'S-1-5-32-519 no existe en Windows');
  const iAcl = script.indexOf('icacls $cfgFile');
  assert.ok(iAcl > 0, 'debe existir icacls sobre $cfgFile');
  const block = script.slice(iAcl, script.indexOf('\n', script.indexOf('WriteAllLines($cfgFile', iAcl)) + 1);
  assert.ok(script.slice(iAcl, iAcl + 400).includes("'*S-1-5-18:F'"));
  assert.ok(script.slice(iAcl, iAcl + 400).includes("'*S-1-5-32-544:F'"));
  assert.ok(script.slice(iAcl, iAcl + 400).includes("'*S-1-5-19:R'"));
  assert.match(script.slice(iAcl, iAcl + 900), /\$LASTEXITCODE -ne 0/);
  assert.match(script.slice(iAcl, iAcl + 900), /acl-failed-/);
  const iWriteLines = script.indexOf('WriteAllLines($cfgFile', iAcl);
  assert.ok(iWriteLines > iAcl, 'las credenciales solo se escriben despues de verificar la ACL');
  assert.ok(script.slice(iAcl - 200, iWriteLines).includes("WriteAllText($cfgFile, ''"));
});

test('lint PowerShell: check-ps-syntax y colisiones excluyen .git, node_modules y dist', () => {
  const root = path.resolve(__dirname, '..');
  for (const rel of ['tools/check-ps-syntax.ps1', 'tools/check-ps-param-collisions.ps1']) {
    const s = fs.readFileSync(path.join(root, rel), 'utf8');
    assert.match(s, /\.git\|node_modules\|dist/);
    assert.match(s, /node_modules/);
    assert.match(s, /dist/);
  }
});
