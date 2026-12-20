// Tests unitarios del centinela (sin red, sin admin, sin credenciales).
// Se ejecutan con: node --test tests/

const fs = require('node:fs');
const net = require('node:net');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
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
  assert.match(out, /apex_len=\d+, entropy=\d+\.\d{2}, digits=\d+/);
  assert.ok(!out.includes('example') && !out.includes('com'), 'la redaccion no debe exponer etiquetas ni TLD');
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

test('instalador y docker fijan AdGuard Home v1.0.2 con verificacion SHA-256', () => {
  const root = path.resolve(__dirname, '..');
  const compose = fs.readFileSync(path.join(root, 'docker', 'docker-compose.yml'), 'utf8');
  assert.match(compose, /image:\s*adguard\/adguardhome:v1\.0\.2\b/);

  const bootstrap = fs.readFileSync(path.join(root, 'scripts', 'bootstrap-adguard-home.ps1'), 'utf8');
  assert.match(bootstrap, /\$PinnedVersion\s*=\s*'v1\.0\.2'/);
  assert.match(bootstrap, /\$Version\s*=\s*'v1\.0\.2'/);
  assert.match(bootstrap, /3ebb7126f159271870586c591a5506225f9e3aeea933b3b9a21f0a00cf13c04a/);
  assert.match(bootstrap, /e5d19389b3399818532b2cf3aa3aaea28888594fc563bd564f5ca06d889634c9/);
  assert.match(bootstrap, /6c2525c05c40a588d97144ab82e520b214efc0eb8cc96ea418e36ba0b5586bd4/);
  assert.match(bootstrap, /Adguard Software Limited/);

  const downloader = fs.readFileSync(path.join(root, 'scripts', 'descargar-componentes.ps1'), 'utf8');
  assert.match(downloader, /\$PinnedAdGuardVersion\s*=\s*'v1\.0\.2'/);
  assert.match(downloader, /3ebb7126f159271870586c591a5506225f9e3aeea933b3b9a21f0a00cf13c04a/);
  assert.match(downloader, /e5d19389b3399818532b2cf3aa3aaea28888594fc563bd564f5ca06d889634c9/);
  assert.match(downloader, /6c2525c05c40a588d97144ab82e520b214efc0eb8cc96ea418e36ba0b5586bd4/);
  assert.match(downloader, /Adguard Software Limited/);

  const installPs1Bootstrap = fs.readFileSync(path.join(root, 'scripts', 'bootstrap-adguard-home.ps1'), 'utf8');
  assert.match(installPs1Bootstrap, /Get-AuthenticodeSignature/);
  assert.match(installPs1Bootstrap, /--check-config/);

  const installerCmd = fs.readFileSync(path.join(root, 'INSTALAR.cmd'), 'utf8');
  assert.match(installerCmd, /AdGuard Home \(v1\.0\.2\)/);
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
  assert.match(snortConf, /ipvar HOME_NET \[__HOME_NET__,127\.0\.0\.1\/32,::1\/128,fe80::\/10,224\.0\.0\.0\/4\]/);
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

test('snort-notify: cola persistente fail-closed, restauracion de contadores y timeouts ampliados', () => {
  const root = path.resolve(__dirname, '..');
  const notify = fs.readFileSync(path.join(root, 'scripts', 'snort-notify.ps1'), 'utf8');
  assert.match(notify, /\$script:TorMaxTimeSeconds\s*=\s*20/);
  assert.match(notify, /\$script:TorConnectTimeoutSeconds\s*=\s*12/);
  assert.match(notify, /\$script:QueueMaxEvents\s*=\s*200/);
  assert.match(notify, /\[int\]\$ConnectTimeoutSeconds\s*=\s*12/);
  assert.match(notify, /'--max-time', \[string\]\$MaxTimeSeconds/);
  assert.match(notify, /'--connect-timeout', \[string\]\$ConnectTimeoutSeconds/);
  assert.match(notify, /\[string\]\$QueueFile\s*=\s*'C:\\Snort\\state\\notify-queue\.json'/);
  assert.match(notify, /function Initialize-NotifyQueue/);
  assert.match(notify, /function Read-NotifyQueue/);
  assert.match(notify, /function Save-NotifyQueue/);
  assert.match(notify, /function Add-NotifyQueueEvent/);
  assert.match(notify, /function Invoke-NotifyQueueDrain/);
  assert.match(notify, /Select-Object -Last \$script:QueueMaxEvents/);
  // Fase 4j (F-04): la asercion anterior exigia '*S-1-5-19:F' (FullControl) sobre la cola;
  // ese permiso excesivo era el bug corregido: ahora LOCAL SERVICE recibe Modify (:M).
  assert.match(notify, /icacls \$tmp \/inheritance:r \/grant:r '\*S-1-5-18:F' '\*S-1-5-32-544:F' '\*S-1-5-19:M'/);
  assert.match(notify, /\$LASTEXITCODE -ne 0/);
  assert.ok(!notify.includes('S-1-5-32-519'));
  assert.match(notify, /\$suppressedBySid\[\$sid\] = \[Math\]::Min\(\$script:SuppressedCap, \(\[int\]\$suppressedBySid\[\$sid\]\) \+ 1 \+ \$supCount\)/);
  const sendIdx = notify.indexOf('$push = Send-SnortNtfyPush -Title $title');
  const failIdx = notify.indexOf('if ($push.Sent)', sendIdx);
  const restoreIdx = notify.indexOf('$suppressedBySid[$sid] = [Math]::Min($script:SuppressedCap, ([int]$suppressedBySid[$sid]) + 1 + $supCount)', failIdx);
  const enqueueIdx = notify.indexOf('Add-NotifyQueueEvent -Path $QueueFile -Title $title -Body $body', restoreIdx);
  assert.ok(sendIdx > 0 && failIdx > sendIdx, 'debe existir el bloque de envio y su comprobacion');
  assert.ok(restoreIdx > failIdx, 'debe restaurar $suppressedBySid cuando falla el push');
  assert.ok(enqueueIdx > restoreIdx, 'debe encolar el evento estructurado cuando falla el push');
  const backoffIdx = notify.indexOf('if ($now -lt $torBackoffUntil)');
  const backoffEnqueue = notify.indexOf('Add-NotifyQueueEvent -Path $QueueFile', backoffIdx);
  assert.ok(backoffIdx > 0 && backoffEnqueue > backoffIdx, 'los eventos durante backoff tambien se encolan');
  assert.match(notify, /Invoke-NotifyQueueDrain -QueuePath \$QueueFile/);
  assert.match(notify, /Cola drenada en orden/);
  assert.match(notify, /contador\s+de eventos agrupados/i);
});

test('fortress-health: Send-FortressAlert sale por Tor SOCKS5 fail-closed, con excepcion local y opt-in explicito', () => {
  const root = path.resolve(__dirname, '..');
  const script = fs.readFileSync(path.join(root, 'scripts', 'fortress-health.ps1'), 'utf8');
  assert.match(script, /function Invoke-FortressTorPost/);
  assert.match(script, /'--socks5-hostname', '127\.0\.0\.1:9050'/);
  assert.match(script, /'--max-time', \[string\]\$MaxTimeSeconds/);
  assert.match(script, /'--connect-timeout', \[string\]\$ConnectTimeoutSeconds/);
  assert.match(script, /Test-FortressTcpPort -Server '127\.0\.0\.1' -Port 9050/);
  assert.match(script, /'fortress-alert-' \+ \[guid\]::NewGuid\(\)\.ToString\('N'\) \+ '\.curlcfg'/);
  assert.match(script, /icacls \$cfgFile \/inheritance:r \/grant:r '\*S-1-5-18:F' '\*S-1-5-32-544:F' '\*S-1-5-19:M'/);
  const aclIdx = script.indexOf('icacls $cfgFile', script.indexOf('function Invoke-FortressTorPost'));
  const writeIdx = script.indexOf('WriteAllLines($cfgFile', aclIdx);
  assert.ok(aclIdx > 0 && writeIdx > aclIdx, 'la ACL del .curlcfg debe aplicarse antes de escribir secretos');
  assert.match(script.slice(aclIdx, writeIdx), /\$LASTEXITCODE -ne 0/);
  assert.match(script, /tor-socks5-down/);
  assert.match(script, /ALERTS_ALLOW_DIRECT/);
  assert.match(script, /FORTRESS_ALERTS_ALLOW_DIRECT/);
  assert.match(script, /Test-FortressLocalHttpUrl/);
  assert.match(script, /tor-failed fail-closed/);
  assert.match(script, /FORTRESS_TELEGRAM_API_BASE/);
  assert.match(script, /if \(-not \$ntfySent -and \$allowDirect\)/);
  assert.match(script, /if \(-not \$tgSent -and \$allowDirect\)/);
  const sendStart = script.indexOf('function Send-FortressAlert');
  const sendBody = script.slice(sendStart);
  assert.ok(sendBody.includes('Invoke-FortressTorPost -Url $config.NtfyUrl -Headers $ntfyHeaders -Body $text'));
  assert.ok(sendBody.includes('Invoke-FortressTorPost -Url $tgApi -Headers $tgHeaders -Body $formBody'));
  const envExample = fs.readFileSync(path.join(root, 'config', '.env.example'), 'utf8');
  assert.match(envExample, /ALERTS_ALLOW_DIRECT=0/);
});

test('tools/check-md-quality.py: fixture limpio pasa y detecta Markdown roto o artefactos MT', () => {
  const root = path.resolve(__dirname, '..');
  const validator = path.join(root, 'tools', 'check-md-quality.py');
  assert.ok(fs.existsSync(validator), 'debe existir tools/check-md-quality.py');
  const candidates = process.platform === 'win32' ? ['python', 'py', 'python3'] : ['python3', 'python'];
  let python = null;
  for (const c of candidates) {
    const r = spawnSync(c, ['--version'], { encoding: 'utf8' });
    if (!r.error && r.status === 0) { python = c; break; }
  }
  assert.ok(python, 'se necesita Python para ejecutar check-md-quality.py');
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'mdq-test-'));
  try {
    fs.writeFileSync(path.join(tmp, 'README.md'), '# Guia limpia\n\nTexto con `codigo` y **negrita** correcta.\n\n| Col A | Col B |\n|---|---|\n| 1 | 2 |\n');
    let r = spawnSync(python, [validator, '--root', tmp, '--mode', 'repo'], { encoding: 'utf8' });
    assert.strictEqual(r.status, 0, r.stdout + r.stderr);
    assert.match(r.stdout, /OK: 1 ficheros Markdown validados sin errores/);

    fs.writeFileSync(path.join(tmp, 'README.md'), '# Guia rota\n\n- **:** texto\n- **** roto\n- ( ) y [ ]\n- `sin cerrar\n- Troublehooting Meerwasser\n\n| A | B |\n|---|---|\n| solo |\n');
    r = spawnSync(python, [validator, '--root', tmp, '--mode', 'repo'], { encoding: 'utf8' });
    assert.notStrictEqual(r.status, 0, 'el validador debe fallar ante Markdown roto');
    assert.match(r.stdout, /negrita vacia o solo con puntuacion/);
    assert.match(r.stdout, /cuatro o mas asteriscos seguidos/);
    assert.match(r.stdout, /comillas invertidas sin cerrar/);
    assert.match(r.stdout, /literal MT roto/);
    assert.match(r.stdout, /fila con 1 columnas; se esperaban 2/);
    assert.match(r.stdout, /parentesis vacios en prosa/);
    assert.match(r.stdout, /corchetes vacios en prosa/);
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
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
  assert.strictEqual(pkg.scripts.test, 'node --test tests/guard.test.js');
  assert.strictEqual(pkg.scripts['test:admin'], 'node --test tests/admin.test.js');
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
  assert.ok(script.slice(iAcl, iAcl + 400).includes("'*S-1-5-19:M'"));
  assert.match(script.slice(iAcl, iAcl + 900), /\$LASTEXITCODE -ne 0/);
  assert.match(script.slice(iAcl, iAcl + 900), /acl-failed-/);
  const iWriteLines = script.indexOf('WriteAllLines($cfgFile', iAcl);
  assert.ok(iWriteLines > iAcl, 'las credenciales solo se escriben despues de verificar la ACL');
  assert.ok(script.slice(iAcl - 500, iWriteLines).includes("WriteAllText($cfgFile, ''"));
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

test('regresion auditoria 2026-12-19: AI DNS Guard redacta logs, valida dominios y fija modelo con fallback', () => {
  const root = path.resolve(__dirname, '..');
  const script = fs.readFileSync(path.join(root, 'scripts', 'ai_dns_guard.js'), 'utf8');
  const logLine = guard.formatDomainForLog('secreto-muy-privado.ejemplo.com');
  assert.ok(!logLine.includes('secreto'), 'aggregate no debe exponer la etiqueta');
  assert.match(logLine, /^sha256:[0-9a-f]{20}/);
  assert.strictEqual(guard.isSafeDomainName('panel.ejemplo.com'), true);
  assert.strictEqual(guard.isSafeDomainName('mal\ninyectado.com'), false);
  assert.strictEqual(guard.isSafeDomainName('mal"icio.com'), false);
  assert.strictEqual(guard.isSafeDomainName('sin-punto'), false);
  assert.match(script, /DEFAULT_GEMINI_MODEL = 'gemini-3\.5-flash-lite'/);
  assert.match(script, /'gemini-3\.8-flash'/);
  assert.ok(!script.includes("'gemini-2.5-flash-lite'"), 'el modelo retirado no debe ser valor de configuracion ni fallback');
  assert.match(script, /function formatDomainForLog/);
  assert.match(script, /Apex Label: \[redacted\]/);
  assert.match(script, /ReadToEndAsync|tlsSocket\.destroy\(\)/);
  assert.match(script, /function isSafeDomainName/);
  const blockStart = script.indexOf('async function blockDomain');
  const blockEnd = script.indexOf('async function unblockDomainCli', blockStart);
  const blockFn = script.slice(blockStart, blockEnd);
  const setRulesIdx = blockFn.indexOf("await aghRequest('/control/filtering/set_rules'");
  const saveQIdx = blockFn.indexOf('saveQuarantine(quarantine)');
  assert.ok(setRulesIdx > 0 && saveQIdx > setRulesIdx, 'la cuarentena debe guardarse despues de set_rules');
  assert.match(blockFn, /rollbackFilteringRules\(originalRules/);
  const syncStart = script.indexOf('async function syncQuarantineExpiry');
  const syncEnd = script.indexOf('async function blockDomain', syncStart);
  const syncFn = script.slice(syncStart, syncEnd);
  const syncSetIdx = syncFn.indexOf("await aghRequest('/control/filtering/set_rules'");
  const syncSaveIdx = syncFn.indexOf('saveQuarantine(');
  assert.ok(syncSetIdx > 0 && syncSaveIdx > syncSetIdx, 'syncQuarantineExpiry no debe guardar antes de confirmar set_rules');
  assert.match(script, /function writeFileAtomic/);
  assert.match(script, /base \+ '\.' \+ process\.pid \+ '\.' \+ crypto\.randomBytes\(6\)\.toString\('hex'\) \+ '\.tmp'/);
  assert.match(script, /function rollbackFilteringRules/);
  assert.match(script, /isIPv4Literal/);
  assert.match(script, /loadPublicSuffixRules/);
});

test('regresion auditoria 2026-12-19: recordDomainTimestamp ordena y conserva los timestamps mas recientes', () => {
  const map = new Map();
  const base = 1700000000000;
  const input = [50000, 40000, 30000, 20000, 10000, 0];
  for (const delta of input) guard.recordDomainTimestamp(map, 'beacon.ejemplo.com', base + delta, 4);
  const times = map.get('beacon.ejemplo.com');
  assert.deepStrictEqual(times, [base + 20000, base + 30000, base + 40000, base + 50000]);
  const beacon = guard.detectBeaconing(times);
  assert.ok(beacon, 'la serie conservada debe seguir detectando beaconing');
  assert.ok(Math.abs(beacon.avg - 10) < 0.01);
});

test('regresion auditoria 2026-12-19: apex para sufijos de dos niveles y punycode', () => {
  assert.strictEqual(guard.extractApexLabel('a.b.empresa.com.ar'), 'empresa');
  assert.strictEqual(guard.extractApexLabel('x.mail.google.co.jp'), 'google');
  assert.strictEqual(guard.extractApexLabel('cdn.servicio.co.uk'), 'servicio');
  assert.strictEqual(guard.extractApexLabel('xn--bcher-kva.example'), 'xn--bcher-kva');
  assert.strictEqual(guard.isPunycodeLabel('XN--BCHER-KVA'), true);
  assert.strictEqual(guard.isPunycodeLabel('example'), false);
});

test('regresion auditoria 2026-12-19: Decoy DNS rompe cache con subdominio y reutiliza resolver', () => {
  const root = path.resolve(__dirname, '..');
  const script = fs.readFileSync(path.join(root, 'scripts', 'decoy_dns.js'), 'utf8');
  const q1 = decoy.buildDecoyQueryName('example.com');
  const q2 = decoy.buildDecoyQueryName('example.com');
  assert.match(q1, /^d[0-9a-f]{10}\.example\.com$/);
  assert.notStrictEqual(q1, q2);
  assert.match(script, /buildDecoyQueryName\(pickRandomDomain\(\)\)/);
  assert.match(script, /sharedResolver/);
  assert.match(script, /sharedResolver\.cancel\(\)/);
});

test('regresion auditoria 2026-12-19: failsafe es fail-closed por defecto y la emergencia requiere opt-in', () => {
  const root = path.resolve(__dirname, '..');
  const fsSafe = fs.readFileSync(path.join(root, 'scripts', 'failsafe-dns.ps1'), 'utf8');
  assert.match(fsSafe, /\[switch\]\$AllowEmergencyFailOpen/);
  assert.match(fsSafe, /FAILSAFE_ALLOW_FAILOPEN/);
  assert.match(fsSafe, /'FAILSAFE_FAILCLOSED'/);
  assert.match(fsSafe, /'Global\\FortressFailsafe'/);
  assert.ok(!fsSafe.includes("'Local\\FortressFailsafe'"));
  assert.match(fsSafe, /Enter-FortressStateLock/);
  assert.match(fsSafe, /ResetServerAddresses/);
  assert.match(fsSafe, /isFortressV6/);
  const fcIdx = fsSafe.indexOf('if (-not $script:FailOpenAllowed)');
  const emIdx = fsSafe.indexOf('Set-FortressRules $false', fcIdx);
  const alertIdx = fsSafe.indexOf('FAILSAFE_EMERGENCY', emIdx);
  assert.ok(fcIdx > 0 && emIdx > fcIdx && alertIdx > emIdx, 'la alerta de emergencia debe enviarse despues de desactivar reglas');
  const envExample = fs.readFileSync(path.join(root, 'config', '.env.example'), 'utf8');
  assert.match(envExample, /FAILSAFE_ALLOW_FAILOPEN=0/);
});

test('regresion auditoria 2026-12-19: fortress-health valida HTTP, aisla SOCKS y protege alert-state', () => {
  const root = path.resolve(__dirname, '..');
  const script = fs.readFileSync(path.join(root, 'scripts', 'fortress-health.ps1'), 'utf8');
  assert.match(script, /function Enter-FortressStateLock/);
  assert.match(script, /function Exit-FortressStateLock/);
  assert.match(script, /'--proxy-user', \(\$isolationUser \+ ':isolate'\)/);
  assert.match(script, /'-w'/);
  assert.match(script, /\$httpCode -ge 200 -and \$httpCode -lt 300/);
  assert.match(script, /ReadToEndAsync\(\)/);
  assert.match(script, /Global\\FortressAlertState/);
  assert.match(script, /Write-FortressTextAtomic -Path \$statePath -Content \$json/);
  assert.match(script, /function Write-FortressTextAtomic/);
  assert.match(script, /\[regex\]::Replace\(\[string\]\$hostName/);
  assert.match(script, /\[\^\\x20-\\x7E\]/);
  assert.match(script, /\[\\x00-\\x1F\\x7F\]/);
});

test('regresion auditoria 2026-12-19: watchdog y watchdog-guard comparten cerrojo global y reciclan el puente', () => {
  const root = path.resolve(__dirname, '..');
  const wd = fs.readFileSync(path.join(root, 'scripts', 'watchdog.ps1'), 'utf8');
  const guardPs = fs.readFileSync(path.join(root, 'scripts', 'watchdog-guard.ps1'), 'utf8');
  assert.match(wd, /'Global\\FortressWatchdog'/);
  assert.ok(!wd.includes("'Local\\FortressWatchdog'"));
  assert.match(wd, /bind_hosts:/);
  assert.match(wd, /TryParse/);
  assert.match(wd, /Enter-FortressStateLock/);
  assert.match(wd, /Exit-FortressStateLock/);
  assert.match(guardPs, /Enter-FortressStateLock/);
  assert.match(guardPs, /doh-tor-bridge\.js/);
  assert.match(guardPs, /Start-ScheduledTask -TaskName 'AdGuardHome_Fortress_DoHBridge'/);
  assert.match(guardPs, /ai_dns_guard\.js/);
});

test('regresion auditoria 2026-12-19: data, logs y config solo son legibles por SYSTEM y Administradores', () => {
  const root = path.resolve(__dirname, '..');
  const protect = fs.readFileSync(path.join(root, 'scripts', 'protect-fortress.ps1'), 'utf8');
  const repair = fs.readFileSync(path.join(root, 'scripts', 'repair-system.ps1'), 'utf8');
  assert.ok(!protect.includes("foreach ($dir in @('scripts', 'launchers', 'node', 'data', 'logs'))"));
  const pLine = protect.split(/\r?\n/).find((l) => l.includes("foreach ($dir in @('config', 'data', 'logs'))"));
  assert.ok(pLine && !pLine.includes('-UsersRead'));
  assert.ok(protect.includes('function Set-RestrictedAclTree'));
  assert.ok(protect.includes("'/remove:g', '*S-1-5-32-545'"));
  assert.ok(protect.includes("$allowedSids = @('S-1-5-18', 'S-1-5-32-544')"));
  assert.ok(!repair.includes("foreach ($sub in @('data', 'logs', 'node', 'scripts', 'launchers'))"));
  const rLine = repair.split(/\r?\n/).find((l) => l.includes("foreach ($sub in @('config', 'data', 'logs'))"));
  assert.ok(rLine && !rLine.includes('-UsersRead'));
});

test('regresion auditoria 2026-12-19: Snort despliega threshold, evita catch-22, rota con mutex y preserva PATH', () => {
  const root = path.resolve(__dirname, '..');
  const setup = fs.readFileSync(path.join(root, 'scripts', 'setup-snort.ps1'), 'utf8');
  const inst = fs.readFileSync(path.join(root, 'scripts', 'instalar-snort-opcional.ps1'), 'utf8');
  const rot = fs.readFileSync(path.join(root, 'scripts', 'snort-logrotate.ps1'), 'utf8');
  const rev = fs.readFileSync(path.join(root, 'revert_snort.ps1'), 'utf8');
  assert.match(setup, /extras\\snort\\threshold\.append/);
  assert.match(setup, /threshold\.conf/);
  assert.match(setup, /snort\.exe\.sha256/);
  assert.match(setup, /Get-FileHash -LiteralPath \$snortExe -Algorithm SHA256/);
  const catchBlock = inst.slice(inst.indexOf('if (-not $servicio)'), inst.indexOf('$setup = Resolve-SetupScript'));
  assert.ok(catchBlock.length > 0 && !catchBlock.includes('exit 0'), 'sin servicio SnortIDS no debe salir con exito');
  assert.match(inst, /Se ejecutara setup-snort\.ps1/);
  assert.match(inst, /function Resolve-SetupScript/);
  assert.ok(inst.includes("Join-Path $scriptDir 'scripts\\setup-snort.ps1'"));
  assert.match(inst, /if \(-not \$svc\)/);
  assert.match(inst, /integracion NO satisfactoria/);
  assert.match(setup, /-RefreshNetwork/);
  assert.match(setup, /Snort_NetRefresh/);
  assert.match(setup, /Enter-FortressStateLock/);
  assert.match(setup, /FortressSnortService/);
  assert.match(setup, /Exit-FortressStateLock/);
  assert.match(setup, /if \(-not \$registeredSnortSvc\)/);
  assert.match(rot, /'Global\\FortressSnortService'/);
  assert.match(rot, /WaitOne\(0\)/);
  assert.match(rot, /ReleaseMutex/);
  assert.match(rev, /\$origParts -notcontains \$_/);
  assert.match(rev, /GetEnvironmentVariable\('Path', 'Machine'\)/);
  assert.match(rev, /snortAdded/);
});

test('regresion auditoria 2026-12-19: verify_snort sin trafico clearnet, hash y reglas DoQ/anti-fuga', () => {
  const root = path.resolve(__dirname, '..');
  const verify = fs.readFileSync(path.join(root, 'verify_snort.ps1'), 'utf8');
  assert.ok(!verify.includes("GetHostAddresses('example.com')"));
  assert.ok(!verify.includes('example.com'));
  assert.match(verify, /TcpListener\(\[System\.Net\.IPAddress\]::Loopback, 8080\)/);
  assert.match(verify, /'1000001', '1000071', '1000072'/);
  assert.match(verify, /snort\.exe\.sha256/);
  assert.match(verify, /-ge 3\)/);
  const rules = fs.readFileSync(path.join(root, 'config', 'local.rules'), 'utf8');
  const extras = fs.readFileSync(path.join(root, 'extras', 'snort', 'local.rules'), 'utf8');
  assert.strictEqual(rules, extras);
  const lines = rules.split(/\r?\n/);
  for (const sid of ['1000050', '1000051']) {
    const r = lines.find((l) => l.includes('sid:' + sid + ';')) || '';
    assert.ok(!r.includes('$GATEWAY_IP'), sid + ' no debe excluir la puerta de enlace');
    assert.ok(r.includes('![127.0.0.1,::1,$LOCAL_IP]'), sid + ' debe excluir loopback IPv4/IPv6 e IP local');
    assert.match(r, /rev:5;/);
  }
  const doq = lines.find((l) => l.includes('sid:1000113;')) || '';
  assert.match(doq, /^alert udp \$HOME_NET any -> !\$HOME_NET 853 /);
  const threshold = fs.readFileSync(path.join(root, 'extras', 'snort', 'threshold.append'), 'utf8');
  assert.match(threshold, /sig_id 1000113, type limit/);
});

test('regresion auditoria 2026-12-19: ROADMAP base 2.2.10 y documentacion de auditoria actualizada', () => {
  const root = path.resolve(__dirname, '..');
  const files = fs.readdirSync(path.join(root, 'docs')).filter((f) => /^ROADMAP-5\.0\.0(\.[a-z]{2})?\.md$/.test(f));
  assert.strictEqual(files.length, 12);
  for (const f of files) {
    const t = fs.readFileSync(path.join(root, 'docs', f), 'utf8');
    assert.ok(t.includes('2.2.10'), 'ROADMAP debe indicar base 2.2.10: ' + f);
    assert.ok(!t.includes('2.2.4'), 'ROADMAP no debe mantener la base 2.2.4: ' + f);
  }
  assert.match(fs.readFileSync(path.join(root, 'AUDITORIA.md'), 'utf8'), /Auditoría integral 2026-12-19/);
  assert.match(fs.readFileSync(path.join(root, 'AUDITORIA.en.md'), 'utf8'), /Integral audit 2026-12-19/);
  assert.match(fs.readFileSync(path.join(root, 'CHANGELOG.md'), 'utf8'), /Auditoría integral 2026-12-19/);
  assert.match(fs.readFileSync(path.join(root, 'CHANGELOG.en.md'), 'utf8'), /Integral audit 2026-12-19/);
});

test('regresion auditoria 2026-12-19: snort-notify valida HTTP, lee asincrono y sanea control chars', () => {
  const root = path.resolve(__dirname, '..');
  const notify = fs.readFileSync(path.join(root, 'scripts', 'snort-notify.ps1'), 'utf8');
  assert.match(notify, /'-w'/);
  assert.match(notify, /\$httpCode -ge 200 -and \$httpCode -lt 300/);
  assert.match(notify, /ReadToEndAsync\(\)/);
  assert.match(notify, /\[\\x00-\\x1F\\x7F\]/);
});

test('regresion fase 3: failsafe verifica reglas por perfil, DNS IPv4/IPv6 y restauracion reportada', () => {
  const root = path.resolve(__dirname, '..');
  const fsSafe = fs.readFileSync(path.join(root, 'scripts', 'failsafe-dns.ps1'), 'utf8');
  const health = fs.readFileSync(path.join(root, 'scripts', 'fortress-health.ps1'), 'utf8');
  for (const needle of [
    'function Get-FortressProfileContext',
    'function Test-FortressRuleConfiguration',
    'Get-NetFirewallPortFilter',
    'Get-NetFirewallAddressFilter',
    'Get-NetFirewallApplicationFilter',
    'Remove-NetFirewallRule',
    'function Test-FortressRuleMatches',
    '$misconfigured',
    'function Invoke-FortressModeRestore',
    'function Invoke-FailsafeRestoreReport',
    'FAILSAFE_RESTORE_PARTIAL',
    'FAILSAFE_RESTORE_FAILED',
    'FAILSAFE_FAILCLOSED',
    "$MyInvocation.InvocationName -ne '.'",
    'if (-not $script:FailOpenAllowed)',
    "Invoke-FailsafeRestoreReport -Context 'fail-closed'",
    'VerifiedAdapters',
    'FailedAdapters',
    'IPv6Disabled'
  ]) {
    assert.ok(fsSafe.includes(needle), 'failsafe sin: ' + needle);
  }
  assert.ok(fsSafe.includes("if ($activeProfile -eq 'privacy')"));
  assert.ok(fsSafe.includes('$required = @($FortressRules | Where-Object { $_ -notin $script:GlobalPlainDnsRules }) + @($script:PrivacyRules)'));
  assert.ok(fsSafe.includes('$disabled = @($script:GlobalPlainDnsRules)'));
  assert.ok(fsSafe.includes("elseif ($verified.Count -gt 0)"));
  assert.ok(fsSafe.includes("elseif ($rulesOk -or $dnsOk)"));
  assert.ok(fsSafe.includes('$code = 2') && fsSafe.includes('$code = 1'));
  assert.ok(fsSafe.includes('$v6Ok = (-not $isFortressV6) -or'));
  assert.ok(fsSafe.includes('Start-Service -Name \'AdGuardHome\''));
  assert.ok(fsSafe.includes('Test-AdGuardResolves -Attempts 1 -DelaySeconds 0'));
  assert.ok(fsSafe.includes('if ($adguardUp -and $adguardResolves)'));
  assert.ok(health.includes('([^\\r\\n]*)\\r?$'), 'Get-FortressEnvValue debe aceptar CRLF');
});

test('regresion fase 3: concurrencia watchdog, cooldown GoodbyeDPI y alertas fuera del cerrojo', () => {
  const root = path.resolve(__dirname, '..');
  const wd = fs.readFileSync(path.join(root, 'scripts', 'watchdog.ps1'), 'utf8');
  assert.ok(wd.includes('function Invoke-WithWatchdogStateLock'));
  assert.ok(wd.includes("New-FortressSharedMutex -Name 'Global\\FortressWatchdog'"));
  assert.ok(wd.includes('Test-RepairCooldown -Last $lastGoodbyeRestart -Seconds 300'));
  for (const op of [
    'Start-Service -Name "tor"',
    'Stop-Service -Name "tor"',
    'Start-Service -Name "GoodbyeDPI"',
    'Start-Service -Name "SnortIDS"',
    'Restart-Service -Name "SnortIDS"',
    'Stop-Service -Name "AdGuardHome"',
    'Start-Service -Name "AdGuardHome"',
    'Restart-Service -Name "AdGuardHome"',
    'Stop-Service SharedAccess'
  ]) {
    const idx = wd.indexOf(op);
    assert.ok(idx > 0, 'watchdog sin operacion: ' + op);
    const near = wd.slice(Math.max(0, idx - 700), idx + 80);
    assert.ok(near.includes('Invoke-WithWatchdogStateLock') || near.includes('$lockHeld'), op + ' debe estar bajo cerrojo');
  }
  const wdLines = wd.split(/\r?\n/);
  const alertLines = wdLines.filter((l) => l.includes('Send-FortressAlert'));
  assert.ok(alertLines.length >= 3, 'watchdog debe conservar alertas');
  for (const line of alertLines) assert.ok(!line.includes('Invoke-WithWatchdogStateLock'));
  for (const rel of ['snort-health.ps1', 'snort-logrotate.ps1', 'snort-notify.ps1']) {
    const s = fs.readFileSync(path.join(root, 'scripts', rel), 'utf8');
    assert.ok(s.includes('fortress-health.ps1'), rel + ' debe cargar helper compartido');
    assert.ok(s.includes('New-FortressSharedMutex'), rel + ' debe usar mutex con DACL explicita');
  }
  const guardPs = fs.readFileSync(path.join(root, 'scripts', 'watchdog-guard.ps1'), 'utf8');
  assert.ok(guardPs.includes('fortress-health.ps1'));
  assert.ok(guardPs.includes('Enter-FortressStateLock'));
  assert.ok(guardPs.includes('Exit-FortressStateLock'));
});

test('regresion fase 3: verify_snort exige sidecar SHA-256 obligatorio y falla si falta o discrepa', () => {
  const root = path.resolve(__dirname, '..');
  const verify = fs.readFileSync(path.join(root, 'verify_snort.ps1'), 'utf8');
  assert.ok(verify.includes('if (-not (Test-Path -LiteralPath $hashSidecar))'));
  assert.ok(verify.includes('SHA-256 sidecar ausente (snort.exe.sha256)'));
  assert.ok(verify.includes('$hashOk = $false'));
  assert.ok(verify.includes("$expectedHash -match '^[0-9A-Fa-f]{64}$'"));
  assert.ok(verify.includes('SHA-256 NO coincide o sidecar corrupto'));
  assert.ok(verify.includes('SHA-256 no verificable'));
  assert.ok(!verify.includes('SHA-256 sidecar ausente (opcional'));
});

test('regresion fase 3: Decoy DNS reduce ruido por defecto y permite override por entorno', () => {
  const root = path.resolve(__dirname, '..');
  const script = fs.readFileSync(path.join(root, 'scripts', 'decoy_dns.js'), 'utf8');
  assert.ok(script.includes('process.env.DECOY_MIN_DELAY || 90000'));
  assert.ok(script.includes('process.env.DECOY_MAX_DELAY || 240000'));
  const d = decoy.pickRealisticDelayMs();
  assert.ok(d >= 90000 && d <= 240000, `delay por defecto fuera de rango: ${d}`);
});

test('regresion fase 3: simulacion AI DNS Guard con servidor AdGuard falso (cuarentena, rollback, PSL, CLI)', () => {
  const fixture = path.join(__dirname, 'fixtures', 'ai_guard_simulation.js');
  const r = spawnSync(process.execPath, [fixture], { encoding: 'utf8', timeout: 60000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_AI_GUARD_TESTS_OK/);
});

test('regresion fase 3: simulacion PowerShell failsafe (reglas, DNS, restauracion y alertas)', { skip: process.platform !== 'win32' }, () => {
  const fixture = path.join(__dirname, 'fixtures', 'failsafe_simulation.ps1');
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', fixture], { encoding: 'utf8', timeout: 120000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_FAILSAFE_TESTS_OK/);
});

// Nota (Fase 4b): las simulaciones que requieren Administrador
// (health_simulation.ps1 y acl_simulation.ps1) se ejecutan con
// npm run test:admin, no con npm test.

test('regresion fase 3: simulacion PowerShell layouts Snort (repo y desplegado) y propagacion de errores', { skip: process.platform !== 'win32' }, () => {
  const fixture = path.join(__dirname, 'fixtures', 'snort_simulation.ps1');
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', fixture], { encoding: 'utf8', timeout: 90000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_SNORT_LAYOUT_TESTS_OK/);
});

// ---------------------------------------------------------------------------
// Fase 4: regresiones de la auditoria independiente de e8a597b
// ---------------------------------------------------------------------------
test('regresion fase 4 (A1/B6/B8): Snort sin fallback $PSCommandPath, borra tarea huérfana, compara threshold/GUID y sidecar obligatorio', () => {
  const root = path.resolve(__dirname, '..');
  const setup = fs.readFileSync(path.join(root, 'scripts', 'setup-snort.ps1'), 'utf8');
  const revert = fs.readFileSync(path.join(root, 'revert_snort.ps1'), 'utf8');
  const healthA1 = fs.readFileSync(path.join(root, 'scripts', 'fortress-health.ps1'), 'utf8');
  assert.ok(revert.includes("'Snort_NetRefresh'"));
  assert.ok(revert.includes("Join-Path $AdGuardDir 'setup-snort.ps1'"));
  assert.ok(revert.includes("$AdGuardDir = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\\AdGuardHome' }"));
  assert.ok(healthA1.includes('function Assert-SnortScriptNotUserWritable'));
  assert.ok(setup.includes('Assert-SnortScriptNotUserWritable -Path $PSCommandPath'));
  assert.ok(setup.includes("Assert-SnortScriptNotUserWritable -Path (Join-Path $TargetDir 'setup-snort.ps1')"));
  assert.ok(!/if \(-not \(Test-Path -LiteralPath \$refreshScript\)\) \{ \$refreshScript = \$PSCommandPath \}/.test(setup));
  // A1 (Fase 4b): padre + WriteDac/WriteOwner + SIDs de servicio en escritura
  assert.ok(/Split-Path -Parent \$Path/.test(healthA1));
  assert.ok(healthA1.includes('FileSystemRights]::ChangePermissions'));
  assert.ok(healthA1.includes('FileSystemRights]::TakeOwnership'));
  assert.ok(healthA1.includes("if ($sid -notin $privileged)"));
  assert.ok(/S-1-5-19.*S-1-5-20.*S-1-5-6|\$sid -in @\('S-1-5-19', 'S-1-5-20', 'S-1-5-6'\)/.test(healthA1));
  assert.ok(setup.includes('thresholdSame'));
  assert.ok(setup.includes('.npf-guid'));
  assert.ok(setup.includes("guidChanged = $true"));
  assert.ok(!setup.includes('Write-Warning ("No se pudo registrar SHA-256'));
  assert.ok(setup.includes('throw ("No se pudo registrar SHA-256 de snort.exe'));
  const lockIdx = setup.indexOf("New-FortressSharedMutex -Name 'Global\\FortressSnortService'");
  const refreshIdx = setup.indexOf('# B6: leer y comparar SOLO despues de adquirir los cerrojos.');
  assert.ok(lockIdx > 0 && refreshIdx > lockIdx, 'los cerrojos deben adquirirse antes de leer/comparar en RefreshNetwork');
});

test('regresion fase 4 (A2/B1): .curlcfg concede Modify a LOCAL SERVICE y niega Users/Everyone', () => {
  const root = path.resolve(__dirname, '..');
  for (const rel of ['scripts/fortress-health.ps1', 'scripts/snort-notify.ps1']) {
    const src = fs.readFileSync(path.join(root, rel), 'utf8');
    const aclLine = src.split(/\r?\n/).find((l) => l.includes('icacls $cfgFile'));
    assert.ok(aclLine, rel + ' debe aplicar ACL al .curlcfg');
    assert.ok(/S-1-5-19:M/.test(aclLine), rel + ' debe dar Modify a LOCAL SERVICE');
    assert.ok(!/S-1-5-19:R/.test(aclLine), rel + ' no puede dejar solo Read a LOCAL SERVICE');
    assert.ok(!/S-1-5-32-545|S-1-1-0|S-1-5-11/.test(aclLine), rel + ' no debe incluir Users/Everyone/Authenticated');
  }
});

test('regresion fase 4 (A3): setup-snort aplica ACL restringida a SnortDir y verifica herencia/SIDs', () => {
  const root = path.resolve(__dirname, '..');
  const setup = fs.readFileSync(path.join(root, 'scripts', 'setup-snort.ps1'), 'utf8');
  const healthAcl = fs.readFileSync(path.join(root, 'scripts', 'fortress-health.ps1'), 'utf8');
  assert.match(setup, /Set-FortressSnortAcl -SnortDir \$SnortDir/);
  assert.ok(!setup.includes("*S-1-5-19:(OI)(CI)M"), 'setup no puede dar Modify a LOCAL SERVICE en todo C:\\Snort');
  assert.ok(healthAcl.includes("foreach ($sub in @('bin', 'etc'))"));
  assert.ok(healthAcl.includes("'*S-1-5-19:(OI)(CI)RX', '/T', '/C'"));
  assert.ok(healthAcl.includes("LocalAccess = 'M'"));
  assert.ok(healthAcl.includes("LocalAccess = 'RX'"));
  assert.ok(healthAcl.includes('function Set-FortressPathAcl'));
  assert.ok(healthAcl.includes("'*S-1-5-19:(OI)(CI)M', '/T', '/C'"));
  assert.ok(healthAcl.includes('function Assert-FortressSnortAcl'));
  assert.ok(healthAcl.includes('AreAccessRulesProtected'));
  assert.ok(healthAcl.includes('LOCAL SERVICE no debe tener permisos en '));
  assert.ok(healthAcl.includes('LOCAL SERVICE tiene permisos de escritura en '));
});

test('regresion fase 4 (A4/B3/C1/C2/C3): mutex sin Users, alert-state bajo cerrojo y atomico, Telegram', () => {
  const root = path.resolve(__dirname, '..');
  const health = fs.readFileSync(path.join(root, 'scripts', 'fortress-health.ps1'), 'utf8');
  assert.ok(!health.includes("foreach ($limitedSidText in @('S-1-5-32-545', 'S-1-5-19'))"));
  assert.ok(!/New-Object System.Threading.Mutex\(\$false, \$Name\)\s*\n\s*\}/.test(health.split('function New-FortressSharedMutex')[1].split('function Enter-FortressStateLock')[0]), 'sin fallback silencioso a mutex sin DACL');
  assert.ok(health.includes("New-Object System.Security.Principal.SecurityIdentifier('S-1-5-19')"));
  assert.ok(health.includes('function Write-FortressTextAtomic'));
  const atomicBlock = health.split('function Write-FortressTextAtomic')[1].split('function Write-FortressState')[0];
  assert.ok(!atomicBlock.includes('Remove-Item -LiteralPath $Path -Force'), 'no puede borrar el destino antes de colocar el temporal');
  assert.ok(atomicBlock.includes('.bak-'), 'fallback debe conservar el original en .bak hasta completar');
  assert.ok(atomicBlock.includes('Move-Item -LiteralPath $Path -Destination $backup'), 'debe mover el original a .bak, no borrarlo');
  assert.ok(health.includes('if (-not $writeLockGot)'));
  assert.ok(health.includes("'telegram'"));
  assert.ok(health.includes("'::1', '[::1]"));
});

test('regresion fase 4 (A5/B2/B4/B5): cerrojo global en analyzer/apply-dns-profile, failsafe nunca exit 0 sin lock, guard y logrotate', () => {
  const root = path.resolve(__dirname, '..');
  const analyzer = fs.readFileSync(path.join(root, 'scripts', 'fortress-analyzer.ps1'), 'utf8');
  const apply = fs.readFileSync(path.join(root, 'scripts', 'apply-dns-profile.ps1'), 'utf8');
  const failsafe = fs.readFileSync(path.join(root, 'scripts', 'failsafe-dns.ps1'), 'utf8');
  const guard = fs.readFileSync(path.join(root, 'scripts', 'watchdog-guard.ps1'), 'utf8');
  const rotate = fs.readFileSync(path.join(root, 'scripts', 'snort-logrotate.ps1'), 'utf8');
  const health = fs.readFileSync(path.join(root, 'scripts', 'fortress-health.ps1'), 'utf8');
  assert.ok(!analyzer.includes('Global\\FortressWatchdog'), 'analyzer no debe usar el mutex del daemon watchdog');
  assert.ok(analyzer.includes('Enter-FortressAnalyzerLock'));
  assert.ok(analyzer.includes('Exit-FortressAnalyzerLock'));
  assert.ok(analyzer.includes('Enter-FortressStateLock'));
  assert.ok(analyzer.includes('Exit-FortressStateLock'));
  assert.ok(health.includes("MutexName = 'Global\\FortressAnalyzer'"));
  assert.ok(apply.includes('Enter-FortressStateLock'));
  assert.ok(apply.includes('} finally {'));
  const applyTryIdx = apply.search(/try \{\r?\n\s*Copy-Item -Path \$configPath/);
  const applyCopyIdx = apply.indexOf('Copy-Item -Path $configPath -Destination $backup');
  assert.ok(applyTryIdx > 0, 'Copy-Item del respaldo debe estar dentro de try');
  assert.ok(applyCopyIdx > applyTryIdx, 'el respaldo debe copiarse dentro del try');
  assert.ok(failsafe.includes('FAILSAFE_STATE_LOCK_BUSY'));
  assert.ok(failsafe.includes('$exitCode = 2'));
  assert.ok(guard.includes('Test-FortressDnsQuery'));
  assert.ok(!guard.includes('Start-Sleep -Seconds 2\r\n        $script:actions'), 'sin sleep dentro de Ensure-Service');
  const integrityIdx = guard.indexOf('# 4. Integridad del codigo: fuera del cerrojo');
  const firstFinally = guard.indexOf('Exit-FortressStateLock');
  assert.ok(integrityIdx > firstFinally, 'integrity-check -Verify debe ir despues de liberar el cerrojo');
  const restoreIdx = guard.indexOf('$restoreLockHeld = [bool](Enter-FortressStateLock');
  const restoreCmdIdx = guard.indexOf('$integrity -Restore -TargetDir $TargetDir');
  const restoreFinallyIdx = guard.indexOf('Exit-FortressStateLock', restoreCmdIdx);
  assert.ok(restoreIdx > 0 && restoreCmdIdx > restoreIdx, '-Restore debe ir tras re-adquirir Global\\FortressStateLock');
  assert.ok(restoreFinallyIdx > restoreCmdIdx, '-Restore debe liberar el cerrojo en finally');
  assert.ok(rotate.includes('if (Test-Path -LiteralPath $rotateLock) {\r\n        Write-RotateLog \'SKIP\' \'rotacion ya en curso\''));
  assert.ok(rotate.includes('} finally {\r\n    if ($heldRotateLock)'));
});

test('regresion fase 4 (B9/B10/B11/B12/C4): ACL estricta en repair y protect, IPv6 y event_filter', () => {
  const root = path.resolve(__dirname, '..');
  const repair = fs.readFileSync(path.join(root, 'scripts', 'repair-system.ps1'), 'utf8');
  const protect = fs.readFileSync(path.join(root, 'scripts', 'protect-fortress.ps1'), 'utf8');
  const tpl = fs.readFileSync(path.join(root, 'config', 'snort.conf.template'), 'utf8');
  const thr = fs.readFileSync(path.join(root, 'extras', 'snort', 'threshold.append'), 'utf8');
  assert.ok(repair.includes("$restrictedFiles = @('AdGuardHome.yaml', 'AdGuardHome.log', 'watchdog.log',"));
  assert.ok(repair.includes("'*S-1-5-4', '*S-1-5-6', '*S-1-5-19', '*S-1-5-20'"));
  assert.ok(repair.includes('*S-1-5-19'));
  assert.ok(repair.includes('*S-1-5-20'));
  assert.ok(protect.includes('function Set-RestrictedAclTree'));
  assert.ok(protect.includes('AreAccessRulesProtected'));
  assert.ok(protect.includes('if ($script:AclFailures -gt 0)'));
  assert.ok(protect.includes('-Directory -UsersRead'));
  assert.ok(tpl.includes('::1/128'));
  for (const sid of ['1000020', '1000028', '1000030', '1000080', '1000081']) {
    assert.ok(new RegExp('sig_id ' + sid + ',').test(thr), 'threshold sin event_filter para SID ' + sid);
  }
});

test('regresion fase 4 (C5): documentacion de 12 idiomas declara las 7 reglas base del failsafe', () => {
  const root = path.resolve(__dirname, '..');
  const fsSafe = fs.readFileSync(path.join(root, 'scripts', 'failsafe-dns.ps1'), 'utf8');
  const bloc = fsSafe.split('$FortressRules = @(')[1].split(')')[0];
  const count = (bloc.match(/'AdGuard_/g) || []).length;
  assert.strictEqual(count, 7);
  const docs = fs.readdirSync(root).filter((f) => /^AUDITORIA(\.[a-z]{2})?\.md$/.test(f));
  assert.strictEqual(docs.length, 12);
  for (const file of docs) {
    const text = fs.readFileSync(path.join(root, file), 'utf8');
    const line = text.split(/\r?\n/).find((l) => l.includes('censorship') && l.includes('privacy')) || '';
    assert.ok(line.length > 0, file + ' sin linea failsafe fail-closed');
    assert.ok(!/censorship`?[^)]{0,12}5\s+(reglas|reglas de|base|rules|règles|regole|regras|basregler|базов|βασικοί|基础|قواعد|Basis)/i.test(line), file + ' aun declara 5 reglas base en tor/speed/censorship');
    assert.ok(/censorship`?[^)]{0,12}7\s+/.test(line), file + ' debe declarar 7 reglas base en tor/speed/censorship');
  }
});

// ---------------------------------------------------------------------------
// Fase 4b: correccion forense focalizada post-auditoria de 1dba99e
// ---------------------------------------------------------------------------

test('regresion fase 4b (A5): analyzer usa Global\\FortressAnalyzer y nunca Global\\FortressWatchdog', () => {
  const root = path.resolve(__dirname, '..');
  const analyzer = fs.readFileSync(path.join(root, 'scripts', 'fortress-analyzer.ps1'), 'utf8');
  assert.ok(!analyzer.includes('Global\\FortressWatchdog'), 'analyzer no puede mencionar Global\\FortressWatchdog');
  assert.ok(analyzer.includes('Enter-FortressAnalyzerLock'));
  assert.ok(analyzer.includes('Exit-FortressAnalyzerLock'));
  assert.ok(analyzer.includes('Enter-FortressStateLock'));
  assert.ok(analyzer.indexOf('Enter-FortressAnalyzerLock') < analyzer.indexOf('Enter-FortressStateLock'), 'orden: analyzer antes que StateLock');
});

test('regresion fase 4b (B7): setup-snort aborta si falta fortress-health o los cerrojos', () => {
  const root = path.resolve(__dirname, '..');
  const setup = fs.readFileSync(path.join(root, 'scripts', 'setup-snort.ps1'), 'utf8');
  assert.ok(setup.includes("if (-not (Test-Path -LiteralPath $healthHelper -PathType Leaf))"));
  assert.ok(setup.includes('Falta fortress-health.ps1 obligatorio para los cerrojos'));
  assert.ok(setup.includes('No se pudo cargar fortress-health.ps1'));
  assert.ok(setup.includes('Faltan las funciones de cerrojo de fortress-health.ps1'));
  assert.ok(!/if \(Get-Command New-FortressSharedMutex -ErrorAction SilentlyContinue\) \{/.test(setup), 'el lock no puede ser opcional');
});

test('regresion fase 4b (A3 comportamiento): plan ACL de Snort por ambitos sin Modify en bin ni scripts SYSTEM', { skip: process.platform !== 'win32' }, () => {
  const fixture = path.join(__dirname, 'fixtures', 'fase4b_acl_plan.ps1');
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', fixture], { encoding: 'utf8', timeout: 60000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_PHASE4B_ACL_PLAN_OK/);
});

test('regresion fase 4b (A1 comportamiento): script/padre escribible o con SID ajeno a SYSTEM/Admins se rechaza', { skip: process.platform !== 'win32' }, () => {
  const fixture = path.join(__dirname, 'fixtures', 'fase4b_a1.ps1');
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', fixture], { encoding: 'utf8', timeout: 60000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_PHASE4B_A1_OK/);
});

test('regresion fase 4b (A5 comportamiento): lock del analyzer es independiente del watchdog y respeta contencion', { skip: process.platform !== 'win32' }, () => {
  const fixture = path.join(__dirname, 'fixtures', 'fase4b_locks.ps1');
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', fixture], { encoding: 'utf8', timeout: 90000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_PHASE4B_LOCKS_OK/);
});

test('regresion fase 4b (B4 comportamiento): -Restore y reinicios solo dentro de Global\\FortressStateLock', { skip: process.platform !== 'win32' }, () => {
  const fixture = path.join(__dirname, 'fixtures', 'fase4b_guard.ps1');
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', fixture], { encoding: 'utf8', timeout: 90000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_PHASE4B_GUARD_OK/);
});

test('regresion fase 4b (B12 comportamiento): las reglas de fuga excluyen 127.0.0.1 y ::1', { skip: process.platform !== 'win32' }, () => {
  const fixture = path.join(__dirname, 'fixtures', 'fase4b_rules.js');
  const r = spawnSync(process.execPath, [fixture], { encoding: 'utf8', timeout: 30000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_PHASE4B_RULES_OK/);
});

test('regresion fase 4b (B13 comportamiento): isDecoyDomain exige dominio base del pool real compartido con decoy_dns', () => {
  const guardJs = require('../scripts/ai_dns_guard.js');
  const decoyJs = require('../scripts/decoy_dns.js');
  const base = decoyJs.pickRandomDomain();
  assert.ok(decoyJs.DECOY_BASE_DOMAINS instanceof Set && decoyJs.DECOY_BASE_DOMAINS.has(base));
  assert.ok(decoyJs.isKnownDecoyBase(base), 'el pool debe reconocer un dominio base generado');
  assert.strictEqual(guardJs.isDecoyDomain('d0123456789.' + base), true, 'prefijo + dominio del pool debe ser decoy');
  assert.strictEqual(guardJs.isDecoyDomain('d0123456789.evil.example'), false, 'prefijo con dominio ajeno no es decoy');
  assert.strictEqual(guardJs.isDecoyDomain('d0123456789.example.com'), false, 'dominio fuera del pool no es decoy');
  assert.strictEqual(guardJs.isDecoyDomain('d012345678.mit.edu'), false, 'hex incompleto no es decoy');
  const aiSrc = fs.readFileSync(path.resolve(__dirname, '..', 'scripts', 'ai_dns_guard.js'), 'utf8');
  assert.ok(aiSrc.includes("require('./decoy_dns.js')"), 'debe compartir la fuente del pool, no copiarla');
  assert.ok(!aiSrc.includes("'mit.edu'"), 'ai_dns_guard no debe duplicar la lista de dominios base');
});

test('regresion fase 4b (CI-1): npm test no incluye tests Admin-only y existe test:admin', () => {
  const root = path.resolve(__dirname, '..');
  const pkg = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.scripts.test, 'node --test tests/guard.test.js');
  assert.strictEqual(pkg.scripts['test:admin'], 'node --test tests/admin.test.js');
  assert.strictEqual(pkg.scripts['test:all'], 'node --test tests/guard.test.js tests/admin.test.js');
  const guardSrc = fs.readFileSync(path.join(__dirname, 'guard.test.js'), 'utf8');
  assert.ok(!guardSrc.includes("'health_simulation.ps1'\n") || !/test\([^\n]*health_simulation/.test(guardSrc));
  assert.ok(!/spawnSync\('powershell\.exe',[^\n]*acl_simulation\.ps1/.test(guardSrc), 'acl_simulation debe estar en admin.test.js');
  const adminSrc = fs.readFileSync(path.join(__dirname, 'admin.test.js'), 'utf8');
  assert.ok(adminSrc.includes('health_simulation.ps1'));
  assert.ok(adminSrc.includes('acl_simulation.ps1'));
  assert.ok(adminSrc.includes('fase4b_acl_real.ps1'));
});

test('regresion fase 4b (docs 12 idiomas): anexo Fase 4b y aviso de tests Admin-only/test:admin', () => {
  const root = path.resolve(__dirname, '..');
  const docs = fs.readdirSync(root).filter((f) => /^AUDITORIA(\.[a-z]{2})?\.md$/.test(f));
  assert.strictEqual(docs.length, 12);
  for (const file of docs) {
    const text = fs.readFileSync(path.join(root, file), 'utf8');
    assert.match(text, /^### .*4b.*$/m, file + ' sin anexo Fase 4b');
    assert.ok(text.includes('test:admin'), file + ' sin referencia a test:admin');
    assert.ok(text.includes('npm test'), file + ' sin aviso sobre npm test');
  }
});

// ---------------------------------------------------------------------------
// Fase 4c: correccion de C1 y C2 expuestos por el deploy de 4075f12
// ---------------------------------------------------------------------------

test('regresion fase 4c (C1): protect-fortress separa concesiones icacls y falla explicitamente si icacls devuelve distinto de 0', { skip: process.platform !== 'win32' }, () => {
  const root = path.resolve(__dirname, '..');
  const protect = fs.readFileSync(path.join(root, 'scripts', 'protect-fortress.ps1'), 'utf8');
  assert.ok(protect.includes("('*S-1-5-18:' + $suffix + 'F')"), 'concesion SYSTEM debe ir entre parentesis');
  assert.ok(protect.includes("('*S-1-5-32-544:' + $suffix + 'F')"), 'concesion Administradores debe ir entre parentesis');
  assert.ok(protect.includes("('*S-1-5-32-545:' + $suffix + 'RX')"), 'concesion Usuarios debe ir entre parentesis');
  assert.ok(protect.includes("if ($LASTEXITCODE -ne 0) { throw ('icacls codigo ' + $LASTEXITCODE + ': ' + $out) }"), 'debe verificar LASTEXITCODE y lanzar error');
  assert.ok(protect.includes("if ($script:AclFailures -gt 0) {"), 'debe fallar al final si hay errores de ACL');
  const fixture = path.join(__dirname, 'fixtures', 'fase4c_c1.ps1');
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', fixture], { encoding: 'utf8', timeout: 60000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_PHASE4C_C1_OK/);
});

test('regresion fase 4c (C2): setup-snort omite la autocopia cuando origen y destino de revert_snort.ps1 coinciden', { skip: process.platform !== 'win32' }, () => {
  const root = path.resolve(__dirname, '..');
  const setup = fs.readFileSync(path.join(root, 'scripts', 'setup-snort.ps1'), 'utf8');
  assert.ok(setup.includes('function Copy-SnortRevertIfNeeded'), 'debe existir el helper de copia segura');
  assert.ok(setup.includes('Copy-SnortRevertIfNeeded -SourcePath $revSrc -TargetDir $TargetDir'), 'el flujo debe usar el helper');
  assert.ok(!setup.includes("if ($revSrc) { Copy-Item -Path $revSrc -Destination (Join-Path $TargetDir 'revert_snort.ps1') -Force }"), 'sin autocopia directa');
  const fixture = path.join(__dirname, 'fixtures', 'fase4c_c2.ps1');
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', fixture], { encoding: 'utf8', timeout: 60000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_PHASE4C_C2_OK/);
});

test('regresion fase 4c (docs 12 idiomas): anexo Fase 4c en los 12 AUDITORIA', () => {
  const root = path.resolve(__dirname, '..');
  const docs = fs.readdirSync(root).filter((f) => /^AUDITORIA(\.[a-z]{2})?\.md$/.test(f));
  assert.strictEqual(docs.length, 12);
  for (const file of docs) {
    const text = fs.readFileSync(path.join(root, file), 'utf8');
    assert.match(text, /^### .*4c.*$/m, file + ' sin anexo Fase 4c');
    assert.ok(text.includes('C1') && text.includes('C2'), file + ' sin C1/C2');
    assert.ok(text.includes('icacls'), file + ' sin referencia a icacls');
  }
});

// ---------------------------------------------------------------------------
// Fase 4d: C1b (autocopia de watchdog.ps1) y C3 (propagacion de exit)
// ---------------------------------------------------------------------------

test('regresion fase 4d (C1b): setup-snort copia watchdog.ps1 con Copy-SnortRevertIfNeeded y parametro FileName', { skip: process.platform !== 'win32' }, () => {
  const root = path.resolve(__dirname, '..');
  const setup = fs.readFileSync(path.join(root, 'scripts', 'setup-snort.ps1'), 'utf8');
  assert.ok(setup.includes("Copy-SnortRevertIfNeeded -SourcePath $wdSrc -TargetDir $TargetDir -FileName 'watchdog.ps1'"), 'debe copiar watchdog.ps1 con el helper y FileName');
  assert.ok(!setup.includes('Copy-Item -Path $wdSrc -Destination $wdDst'), 'sin autocopia directa de watchdog.ps1');
  assert.ok(setup.includes("[string]$FileName = 'revert_snort.ps1'"), 'FileName debe tener revert_snort.ps1 por defecto');
  assert.ok(setup.includes('$destPath = Join-Path $TargetDir $FileName'), 'el destino debe usar FileName');
  const fixture = path.join(__dirname, 'fixtures', 'fase4d_c1b.ps1');
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', fixture], { encoding: 'utf8', timeout: 60000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_PHASE4D_C1B_OK/);
});

test('regresion fase 4d (C3): install_fortress propaga el exit code de protect-fortress sin imprimir verde', () => {
  const root = path.resolve(__dirname, '..');
  const installer = fs.readFileSync(path.join(root, 'scripts', 'install_fortress.ps1'), 'utf8');
  const start = installer.indexOf('$protectScript = Join-Path $TargetDir "protect-fortress.ps1"');
  assert.ok(start > 0, 'debe existir la zona de protect-fortress');
  const zone = installer.slice(start, start + 900);
  assert.ok(zone.includes('if ($LASTEXITCODE -ne 0)'), 'debe comprobar LASTEXITCODE tras protect-fortress');
  assert.ok(zone.includes('-> ERROR: protect-fortress.ps1 fallo con exit '), 'debe informar del fallo de protect-fortress');
  assert.ok(zone.includes('exit $LASTEXITCODE'), 'debe propagar el exit code');
  const errIdx = zone.indexOf('exit $LASTEXITCODE');
  const okIdx = zone.indexOf('ACL, recuperacion de servicios, guardian y manifiesto aplicados');
  assert.ok(okIdx > errIdx, 'el mensaje verde solo debe aparecer despues de comprobar el exit code');
});

// ---------------------------------------------------------------------------
// Fase 4e: harden-env-acl sin Modify al owner y propagacion de exit
// ---------------------------------------------------------------------------

test('regresion fase 4e (C1): harden-env-acl no concede Modify al propietario, retira su ACE y verifica LASTEXITCODE', { skip: process.platform !== 'win32' }, () => {
  const root = path.resolve(__dirname, '..');
  const harden = fs.readFileSync(path.join(root, 'scripts', 'harden-env-acl.ps1'), 'utf8');
  assert.ok(!/owner\s*\+\s*':\(M\)'/.test(harden), 'harden-env-acl no debe conceder Modify al owner');
  assert.ok(!harden.includes(":(M)'"), 'sin concesion Modify en el script');
  assert.ok(harden.includes("'/remove:g' ('*' + $sid)"), 'debe retirar los ACEs no privilegiados por SID con /remove:g');
  assert.ok(harden.includes('if ($LASTEXITCODE -ne 0)'), 'debe verificar LASTEXITCODE tras icacls');
  const fixture = path.join(__dirname, 'fixtures', 'fase4e_c1.ps1');
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', fixture], { encoding: 'utf8', timeout: 60000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_PHASE4E_C1_OK/);
});

test('regresion fase 4e (C1 propaga exit): install_fortress comprueba el exit de harden-env-acl antes del mensaje verde', () => {
  const root = path.resolve(__dirname, '..');
  const installer = fs.readFileSync(path.join(root, 'scripts', 'install_fortress.ps1'), 'utf8');
  const start = installer.indexOf('$aclScript = Join-Path $TargetDir "harden-env-acl.ps1"');
  assert.ok(start > 0, 'debe existir la zona de harden-env-acl');
  const zone = installer.slice(start, start + 800);
  assert.ok(zone.includes('if ($LASTEXITCODE -ne 0)'), 'debe comprobar LASTEXITCODE tras harden-env-acl');
  assert.ok(zone.includes('-> ERROR: harden-env-acl.ps1 fallo con exit '), 'debe informar del fallo de harden-env-acl');
  assert.ok(zone.includes('exit $LASTEXITCODE'), 'debe propagar el exit code');
  const errIdx = zone.indexOf('exit $LASTEXITCODE');
  const okIdx = zone.indexOf('ACL del .env restringida');
  assert.ok(okIdx > errIdx, 'el mensaje verde solo debe aparecer despues de comprobar el exit code');
});

// ---------------------------------------------------------------------------
// Fase 4f: avisos de test_fortress no son fallo y propagacion de exit
// ---------------------------------------------------------------------------

test('regresion fase 4f (test_fortress): avisos no son fallo y el exit code depende de failCount', () => {
  const root = path.resolve(__dirname, '..');
  const tf = fs.readFileSync(path.join(root, 'scripts', 'test_fortress.ps1'), 'utf8');
  assert.ok(tf.includes('$failCount = 0'), 'debe inicializar failCount');
  assert.ok((tf.match(/\$script:failCount\+\+/g) || []).length >= 2, 'FAILED y ERROR deben incrementar failCount');
  assert.ok(tf.includes('if ($failCount -eq 0)'), 'debe distinguir avisos sin fallos');
  assert.ok(tf.includes('$finalCode = if ($failCount -gt 0) { 1 } else { 0 }'), 'el exit code debe depender solo de failCount');
  assert.ok(!tf.includes('$finalCode = if ($passed -eq $total)'), 'el exit no debe depender de passed -eq total');
});

test('regresion fase 4f (install_fortress): comprueba exit de test_fortress y fija exit 0 al final', () => {
  const root = path.resolve(__dirname, '..');
  const installer = fs.readFileSync(path.join(root, 'scripts', 'install_fortress.ps1'), 'utf8');
  const start = installer.indexOf('$diagScript = Join-Path $repoRoot "scripts\\test_fortress.ps1"');
  assert.ok(start > 0, 'debe existir la zona de test_fortress');
  const zone = installer.slice(start, start + 900);
  assert.ok(zone.includes('if ($LASTEXITCODE -eq 1)'), 'debe tratar exit 1 como fallos reales');
  assert.ok(zone.includes('elseif ($LASTEXITCODE -ne 0)'), 'debe propagar otros codigos no cero');
  const errIdx = zone.indexOf('ERROR: test_fortress.ps1');
  const exitIdx = zone.indexOf('exit 1');
  assert.ok(errIdx > 0 && exitIdx > errIdx, 'el mensaje de fallo debe ir antes del exit no cero');
  const lines = installer.split(/\r?\n/).map((l) => l.trim()).filter((l) => l.length > 0);
  assert.strictEqual(lines[lines.length - 1], 'exit 0', 'el script debe fijar exit 0 explicito al final');
});

// ---------------------------------------------------------------------------
// Fase 4g: Assert-SnortScriptNotUserWritable permite RX y rechaza solo write
// ---------------------------------------------------------------------------

test('regresion fase 4g (A1 estatico): el archivo hoja filtra write bits y permite solo lectura', () => {
  const root = path.resolve(__dirname, '..');
  const health = fs.readFileSync(path.join(root, 'scripts', 'fortress-health.ps1'), 'utf8');
  const start = health.indexOf('function Assert-SnortScriptNotUserWritable');
  assert.ok(start > 0, 'debe existir Assert-SnortScriptNotUserWritable');
  const end = health.indexOf('\n# A3:', start);
  assert.ok(end > start, 'debe delimitarse la funcion');
  const fn = health.slice(start, end);
  assert.ok(fn.includes('$writeBits'), 'la funcion debe definir writeBits');
  const leafStart = fn.indexOf('$fileAcl');
  const parentStart = fn.indexOf('$parent = Split-Path');
  assert.ok(leafStart > 0 && parentStart > leafStart, 'debe existir el bloque del archivo hoja');
  const leaf = fn.slice(leafStart, parentStart);
  assert.ok(leaf.includes('-band $writeBits'), 'el archivo hoja debe filtrar por writeBits');
  assert.ok(leaf.includes('tiene write para SID no privilegiado'), 'debe rechazar solo SIDs no privilegiados con write');
  assert.ok(!leaf.includes('tiene un ACE Allow para un SID no privilegiado'), 'sin rechazo incondicional de SIDs no privilegiados');
});

test('regresion fase 4g (A1 comportamiento): RX en hoja se acepta, M se rechaza y sin Users se acepta', { skip: process.platform !== 'win32' }, () => {
  const fixture = path.join(__dirname, 'fixtures', 'fase4g_a1.ps1');
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', fixture], { encoding: 'utf8', timeout: 60000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_PHASE4G_A1_OK/);
});

// ---------------------------------------------------------------------------
// Fase 4h: harden-env-acl por SID privilegiado y restart de Snort_Notify_Watcher
// ---------------------------------------------------------------------------

test('regresion fase 4h (harden-env-acl): retira ACEs no privilegiados por SID y no usa /remove:g $owner', () => {
  const root = path.resolve(__dirname, '..');
  const harden = fs.readFileSync(path.join(root, 'scripts', 'harden-env-acl.ps1'), 'utf8');
  assert.ok(harden.includes("$privileged = @('S-1-5-18', 'S-1-5-32-544')"), 'debe declarar los SIDs privilegiados permitidos');
  assert.ok(/foreach\s*\(\s*\$rule\s+in\s+\$acl\.Access\s*\)/.test(harden), 'debe recorrer $acl.Access con foreach ($rule in ...)');
  assert.ok(harden.includes("'/remove:g' ('*' + $sid)"), 'debe retirar cada ACE no privilegiado por su SID');
  assert.ok(!harden.includes("'/remove:g' $owner"), 'no debe conservar el patron buggy /remove:g $owner');
  assert.ok(!/\/remove:g['\"]?\s+\$owner/.test(harden), 'sin patron /remove:g $owner');
});

test('regresion fase 4h (setup-snort): reinicia Snort_Notify_Watcher tras desplegar snort-notify.ps1', () => {
  const root = path.resolve(__dirname, '..');
  const setup = fs.readFileSync(path.join(root, 'scripts', 'setup-snort.ps1'), 'utf8');
  assert.ok(setup.includes("Stop-ScheduledTask -TaskName 'Snort_Notify_Watcher'"), 'debe detener Snort_Notify_Watcher si esta Running');
  assert.ok(setup.includes("Start-ScheduledTask -TaskName 'Snort_Notify_Watcher'"), 'debe arrancar Snort_Notify_Watcher tras el reinicio');
});

// ---------------------------------------------------------------------------
// Fase 4i: snort-notify sin icacls sobre state/cola como LOCAL SERVICE
// ---------------------------------------------------------------------------

test('regresion fase 4i (snort-notify): sin icacls sobre state/cola y mantiene .curlcfg con LOCAL SERVICE M', () => {
  const root = path.resolve(__dirname, '..');
  const snort = fs.readFileSync(path.join(root, 'scripts', 'snort-notify.ps1'), 'utf8');
  assert.ok(/icacls\s+\$cfgFile[^\r\n]*S-1-5-19:M/.test(snort), 'debe mantener icacls .curlcfg con LOCAL SERVICE:M (A2)');
  assert.ok(!/icacls[^\r\n]*\bstate\b/i.test(snort), 'sin icacls sobre state');
  assert.ok(!/icacls[^\r\n]*notify-queue/i.test(snort), 'sin icacls sobre notify-queue');
  const start = snort.indexOf('function Initialize-NotifyQueue');
  assert.ok(start > 0, 'debe existir Initialize-NotifyQueue');
  const end = snort.indexOf('\nfunction Read-NotifyQueue', start);
  assert.ok(end > start, 'debe delimitarse Initialize-NotifyQueue');
  assert.ok(!/icacls/i.test(snort.slice(start, end)), 'Initialize-NotifyQueue no debe aplicar icacls');
});

test('regresion fase 4i (snort-notify): Initialize-NotifyQueue sin throw y log antes de la cola', () => {
  const root = path.resolve(__dirname, '..');
  const snort = fs.readFileSync(path.join(root, 'scripts', 'snort-notify.ps1'), 'utf8');
  const start = snort.indexOf('function Initialize-NotifyQueue');
  assert.ok(start > 0, 'debe existir Initialize-NotifyQueue');
  const end = snort.indexOf('\nfunction Read-NotifyQueue', start);
  assert.ok(end > start, 'debe delimitarse Initialize-NotifyQueue');
  assert.ok(!/\bthrow\b/.test(snort.slice(start, end)), 'Initialize-NotifyQueue no debe lanzar throw');
  const callMatch = snort.match(/try\s*\{\s*Initialize-NotifyQueue\s+-Path\s+\$QueueFile\s*\}\s*catch\s*\{([\s\S]*?)\n\}/);
  assert.ok(callMatch, 'la llamada a Initialize-NotifyQueue debe estar en try/catch');
  assert.ok(/Write-NotifyLog\s+'WARN'/.test(callMatch[1]) && callMatch[1].includes('Initialize-NotifyQueue fallo'), 'el catch debe registrar el fallo con Write-NotifyLog');
  const logIdx = snort.indexOf('Watcher snort-notify iniciado sobre $AlertFile');
  const initIdx = snort.indexOf('Initialize-NotifyQueue -Path $QueueFile');
  assert.ok(logIdx > 0 && initIdx > logIdx, 'la primera linea de log debe escribirse antes de Initialize-NotifyQueue');
});

// ---------------------------------------------------------------------------
// Fase 4j (P0): F-02, F-03, F-04
// ---------------------------------------------------------------------------

test('regresion fase 4j (F-02): snort-logrotate re-aplica ACL a alert.ids tras la rotacion', () => {
  const root = path.resolve(__dirname, '..');
  const rotate = fs.readFileSync(path.join(root, 'scripts', 'snort-logrotate.ps1'), 'utf8');
  const icaclsIdx = rotate.search(/icacls\s+\$alertFile[^\r\n]*'\*S-1-5-19:R'/);
  assert.ok(icaclsIdx > 0, 'debe aplicar icacls a alert.ids con LOCAL SERVICE:R');
  assert.ok(/icacls\s+\$alertFile[^\r\n]*'\*S-1-5-18:F'/.test(rotate), 'debe conservar SYSTEM:F');
  assert.ok(/icacls\s+\$alertFile[^\r\n]*'\*S-1-5-32-544:F'/.test(rotate), 'debe conservar Administradores:F');
  const newAlertIdx = rotate.indexOf('[System.IO.File]::WriteAllText($alertFile');
  assert.ok(newAlertIdx > 0 && icaclsIdx > newAlertIdx, 'la ACL debe aplicarse despues de crear el alert.ids nuevo');
  assert.ok(rotate.slice(icaclsIdx).includes('$LASTEXITCODE -ne 0'), 'debe comprobar $LASTEXITCODE tras icacls');
});

test('regresion fase 4j (F-03): fortress-health.ps1 se incluye en el plan y la verificacion ACL con RX', () => {
  const root = path.resolve(__dirname, '..');
  const health = fs.readFileSync(path.join(root, 'scripts', 'fortress-health.ps1'), 'utf8');
  const plan = health.slice(health.indexOf('function Get-FortressSnortAclPlan'), health.indexOf('function Get-FortressAclSidRights'));
  assert.ok(plan.includes("Name = 'fortress_health_ps1'"), 'el plan debe incluir fortress_health_ps1');
  assert.ok(/Name = 'fortress_health_ps1'[^\r\n]*Rel = 'fortress-health\.ps1'[^\r\n]*LocalAccess = 'RX'[^\r\n]*S-1-5-19:RX/.test(plan), 'fortress-health.ps1 debe tener LOCAL SERVICE:RX en el plan');
  const check = health.slice(health.indexOf('function Assert-FortressSnortAcl'), health.indexOf('function Set-FortressPathAcl'));
  assert.ok(/Label = 'fortress_health_ps1'[^\r\n]*fortress-health\.ps1[^\r\n]*Local = 'RX'[^\r\n]*Optional = \$false/.test(check), 'Assert-FortressSnortAcl debe verificar fortress-health.ps1 con RX');
});

test('regresion fase 4j (F-04): Save-NotifyQueue usa temporal unico, ACL Modify y reemplazo atomico', () => {
  const root = path.resolve(__dirname, '..');
  const snort = fs.readFileSync(path.join(root, 'scripts', 'snort-notify.ps1'), 'utf8');
  const start = snort.indexOf('function Save-NotifyQueue');
  assert.ok(start > 0, 'debe existir Save-NotifyQueue');
  const end = snort.indexOf('\nfunction Add-NotifyQueueEvent', start);
  assert.ok(end > start, 'debe delimitarse Save-NotifyQueue');
  const fn = snort.slice(start, end);
  assert.ok(/NewGuid\(\)/.test(fn), 'el temporal debe usar un nombre unico con NewGuid');
  assert.ok(fn.includes("'*S-1-5-19:M'"), 'la ACL del temporal debe ser LOCAL SERVICE:M');
  assert.ok(!fn.includes("'*S-1-5-19:F'"), 'la ACL del temporal no debe ser FullControl (:F)');
  assert.ok(/Move-Item|File\.Replace/.test(fn), 'debe reemplazar el destino con Move-Item o File.Replace');
  assert.ok(fn.includes("$LASTEXITCODE -ne 0"), 'debe comprobar $LASTEXITCODE de icacls');
  assert.ok(fn.includes("Write-NotifyLog 'WARN'"), 'debe registrar el fallo con Write-NotifyLog WARN');
});

// ---------------------------------------------------------------------------
// Fase 4j (P1/P2)
// ---------------------------------------------------------------------------

test('regresion fase 4j (F-05): CI ejecuta npm test y corrige exclusiones obsoletas de Snort', () => {
  const root = path.resolve(__dirname, '..');
  const ci = fs.readFileSync(path.join(root, '.github', 'workflows', 'main.yml'), 'utf8');
  assert.ok(ci.includes('run: npm test'), 'CI debe ejecutar npm test');
  assert.ok(!ci.includes('node --test tests/'), 'CI no debe ejecutar node --test tests/');
  const m = ci.match(/\$exclusions\s*=\s*@\(([\s\S]*?)\)/);
  assert.ok(m, 'debe existir la lista $exclusions');
  for (const name of ['setup-snort.ps1', 'snort-health.ps1', 'snort-logrotate.ps1', 'snort-notify.ps1']) {
    assert.ok(!m[1].includes(name), `${name} no debe estar en exclusiones (ya se copia en scriptsToCopy)`);
  }
});

test('regresion fase 4j (F-06): failsafe_simulation no usa $Profile y PSSA sin bloqueantes', () => {
  const root = path.resolve(__dirname, '..');
  const sim = fs.readFileSync(path.join(root, 'tests', 'fixtures', 'failsafe_simulation.ps1'), 'utf8');
  assert.ok(!/\$Profile\b/.test(sim), 'failsafe_simulation.ps1 no debe usar $Profile');
  assert.ok(sim.includes('SuppressMessageAttribute'), 'debe declarar la supresion justificada de PSReviewUnusedParameter');
});

test('regresion fase 4j (F-07): rotate-upstream usa Global\\FortressStateLock con exit 2 si falla', () => {
  const root = path.resolve(__dirname, '..');
  const rotate = fs.readFileSync(path.join(root, 'scripts', 'rotate-upstream.ps1'), 'utf8');
  assert.ok(rotate.includes('Enter-FortressStateLock -TimeoutMs 15000'), 'debe adquirir el cerrojo global con timeout');
  assert.ok(rotate.includes('Exit-FortressStateLock'), 'debe liberar el cerrojo en finally');
  const lockIdx = rotate.indexOf('Enter-FortressStateLock -TimeoutMs 15000');
  const stopIdx = rotate.indexOf("Stop-Service -Name 'AdGuardHome'");
  assert.ok(lockIdx > 0 && stopIdx > lockIdx, 'el cerrojo debe adquirirse antes de parar AdGuardHome');
  const failSlice = rotate.slice(lockIdx, lockIdx + 400);
  assert.ok(/if \(-not \(Enter-FortressStateLock/.test(rotate.slice(lockIdx - 120, lockIdx + 120)) || failSlice.includes('exit 2'), 'debe salir con codigo 2 si el cerrojo falla');
  assert.ok(rotate.includes('exit 2'), 'debe usar exit 2 cuando el cerrojo no se obtiene');
});

test('regresion fase 4j (F-08): setup-snort aplica ACL antes de arrancar watcher, cubre Ready/Running, trigger periodico y LASTEXITCODE', () => {
  const root = path.resolve(__dirname, '..');
  const setup = fs.readFileSync(path.join(root, 'scripts', 'setup-snort.ps1'), 'utf8');
  const aclIdx = setup.indexOf('Set-FortressSnortAcl -SnortDir');
  const startIdx = setup.indexOf("Start-ScheduledTask -TaskName 'Snort_Notify_Watcher'");
  assert.ok(aclIdx > 0 && startIdx > aclIdx, 'Set-FortressSnortAcl debe ejecutarse antes de Start-ScheduledTask del watcher');
  assert.ok(setup.includes("$notifyTaskFinal.State -eq 'Ready'"), 'debe cubrir State Ready');
  assert.ok(setup.includes("$notifyTaskFinal.State -eq 'Running'"), 'debe cubrir State Running');
  assert.ok(setup.includes('Start-Sleep -Seconds 30'), 'debe verificar que sigue Running a los 30s');
  assert.ok(/New-ScheduledTaskTrigger -Once[^\r\n]*-RepetitionInterval \(New-TimeSpan -Minutes 5\)/.test(setup), 'debe anadir trigger periodico de 5 minutos');
  assert.ok(setup.includes('Write-SnortTextAtomic'), 'debe escribir snort.conf/rules/threshold de forma atomica');
  assert.ok(/RotateTopic[\s\S]{0,400}\$LASTEXITCODE -ne 0/.test(setup), 'debe comprobar LASTEXITCODE tras -RotateTopic');
  assert.ok(/intScript -Create[\s\S]{0,300}\$LASTEXITCODE -ne 0/.test(setup), 'debe comprobar LASTEXITCODE tras integrity-check -Create');
});

test('regresion fase 4j (F-10): snort-health vigila State/LastTaskResult/Snort_NetRefresh y watchdog filtra y limita reintentos', () => {
  const root = path.resolve(__dirname, '..');
  const health = fs.readFileSync(path.join(root, 'scripts', 'snort-health.ps1'), 'utf8');
  assert.ok(health.includes('Snort_NetRefresh'), 'snort-health debe vigilar Snort_NetRefresh');
  assert.ok(health.includes("$task.State -ne 'Running'"), 'snort-health debe avisar si el watcher no esta Running');
  assert.ok(health.includes('LastTaskResult'), 'snort-health debe revisar LastTaskResult');
  assert.ok(health.includes('267009'), 'debe excluir 267009 (tarea en ejecucion)');
  const wd = fs.readFileSync(path.join(root, 'scripts', 'watchdog.ps1'), 'utf8');
  assert.ok(wd.includes("$_.Name -eq 'powershell.exe'"), 'watchdog debe filtrar por Name=powershell.exe');
  assert.ok(wd.includes('$maxRetries = 3'), 'watchdog debe fijar tope de reintentos');
  assert.ok(wd.includes('SNORT_NOTIFY_FAILED'), 'watchdog debe alertar tras el tope');
  assert.ok(wd.includes("Join-Path $snortDirSetting 'log\\alert.ids'"), 'watchdog debe derivar rutas de alert.ids desde config');
  assert.ok(!wd.includes("'C:\\Snort\\log\\alert.ids'"), 'watchdog sin ruta fija de alert.ids');
  const tf = fs.readFileSync(path.join(root, 'scripts', 'test_fortress.ps1'), 'utf8');
  assert.ok(tf.includes('Snort_Notify_Watcher'), 'test_fortress debe mencionar Snort_Notify_Watcher');
  assert.ok(tf.includes('return "WARN"'), 'Snort no activo debe ser AVISO, no fallo');
});

test('regresion fase 4j (F-11): comprobacion de LASTEXITCODE en scripts de ACL e integridad', () => {
  const root = path.resolve(__dirname, '..');
  const checks = [
    ['scripts/setup-unbound.ps1', /icacls \$UnboundDir[\s\S]{0,300}\$LASTEXITCODE -ne 0/],
    ['scripts/protect-fortress.ps1', /icacls \$TargetDir \/save[\s\S]{0,300}\$LASTEXITCODE -ne 0/],
    ['scripts/protect-env-secrets.ps1', /-File \$aclHelper[\s\S]{0,300}\$LASTEXITCODE -ne 0/],
    ['scripts/install_fortress.ps1', /-File \$browserScript[\s\S]{0,300}\$LASTEXITCODE -ne 0/],
    ['scripts/install_fortress.ps1', /-File \$privacyScript[\s\S]{0,300}\$LASTEXITCODE -ne 0/],
    ['scripts/install_fortress.ps1', /-Create -TargetDir \$TargetDir[\s\S]{0,300}\$LASTEXITCODE -ne 0/]
  ];
  for (const [rel, re] of checks) {
    const content = fs.readFileSync(path.join(root, rel), 'utf8');
    assert.ok(re.test(content), `${rel} debe comprobar $LASTEXITCODE (${re})`);
  }
});

test('regresion fase 4j (F-13): snort-notify registra el tipo de InnerException sin secretos', () => {
  const root = path.resolve(__dirname, '..');
  const snort = fs.readFileSync(path.join(root, 'scripts', 'snort-notify.ps1'), 'utf8');
  assert.ok(snort.includes('InnerException.GetType().Name'), 'debe incluir InnerException.GetType().Name');
  assert.ok(snort.includes("-inner-"), 'debe anadir el sufijo -inner- al error');
});

test('regresion fase 4j (F-15): decoy_dns no cuenta ENOTFOUND/ENODATA como fallo consecutivo', () => {
  assert.strictEqual(typeof decoy.nextConsecutiveFailures, 'function');
  assert.strictEqual(decoy.isDecoyFailureCode('ENOTFOUND'), false);
  assert.strictEqual(decoy.isDecoyFailureCode('ENODATA'), false);
  assert.strictEqual(decoy.isDecoyFailureCode('ETIMEOUT'), true);
  assert.strictEqual(decoy.nextConsecutiveFailures(2, 'ENOTFOUND'), 2);
  assert.strictEqual(decoy.nextConsecutiveFailures(2, 'ENODATA'), 2);
  assert.strictEqual(decoy.nextConsecutiveFailures(2, 'ETIMEOUT'), 3);
});

test('regresion fase 4j (F-17): uninstall_fortress retira las tareas programadas de Snort', () => {
  const root = path.resolve(__dirname, '..');
  const un = fs.readFileSync(path.join(root, 'scripts', 'uninstall_fortress.ps1'), 'utf8');
  for (const name of ['Snort_Notify_Watcher', 'Snort_Health', 'Snort_LogRotate', 'Snort_NetRefresh']) {
    assert.ok(un.includes(name), `uninstall_fortress.ps1 debe retirar ${name}`);
  }
});

test('regresion fase 4j (F-18): dns-probe y ai_dns_guard usan RNG criptografico', () => {
  const root = path.resolve(__dirname, '..');
  const probe = fs.readFileSync(path.join(root, 'scripts', 'dns-probe.js'), 'utf8');
  const guardJs = fs.readFileSync(path.join(root, 'scripts', 'ai_dns_guard.js'), 'utf8');
  assert.ok(!probe.includes('Math.random('), 'dns-probe.js no debe usar Math.random');
  assert.ok(probe.includes('crypto.randomInt'), 'dns-probe.js debe usar crypto.randomInt');
  assert.ok(!guardJs.includes('fortress-fallback-salt'), 'ai_dns_guard.js no debe usar sal fija');
  assert.ok(/crypto\.randomBytes\(16\)\.toString\('hex'\)/.test(guardJs), 'ai_dns_guard.js debe generar sal efimera con crypto.randomBytes');
});

test('regresion fase 4j (F-12/F-21/F-22): docs 12 idiomas con -SkipEnvAcl, 56 reglas, 600s y anexo 4j', () => {
  const root = path.resolve(__dirname, '..');
  const docs = fs.readdirSync(root).filter((f) => /^AUDITORIA(\.[a-z]{2})?\.md$/.test(f));
  assert.strictEqual(docs.length, 12, 'debe haber 12 AUDITORIA');
  for (const file of docs) {
    const text = fs.readFileSync(path.join(root, file), 'utf8');
    assert.ok(!/sin -SkipEnvAcl/i.test(text), `${file} no debe decir "sin -SkipEnvAcl"`);
    assert.ok(text.includes('-SkipEnvAcl'), `${file} debe documentar que -SkipEnvAcl existe`);
    assert.ok(text.includes('MaxCircuitDirtiness 600'), `${file} debe declarar MaxCircuitDirtiness 600`);
    assert.ok(!text.includes('MaxCircuitDirtiness 1800'), `${file} no debe declarar MaxCircuitDirtiness 1800`);
    const ruleLines = text.split(/\r?\n/).filter((l) => l.includes('1000090') || l.includes('informe-snort'));
    assert.ok(ruleLines.length > 0, `${file} sin lineas de reglas Snort`);
    for (const line of ruleLines) {
      assert.ok(!/\b55\b/.test(line), `${file} aun declara 55 reglas: ${line.slice(0, 80)}`);
    }
    assert.ok(text.includes('F-02') && text.includes('F-18') && text.includes('4j'), `${file} debe incluir el anexo Fase 4j`);
  }
  const cl = fs.readdirSync(root).filter((f) => /^CHANGELOG(\.[a-z]{2})?\.md$/.test(f));
  assert.strictEqual(cl.length, 12, 'debe haber 12 CHANGELOG');
  for (const file of cl) {
    const text = fs.readFileSync(path.join(root, file), 'utf8');
    for (const phase of ['4b', '4c', '4d', '4e', '4f', '4g', '4h', '4i', '4j']) {
      assert.ok(text.includes(phase), `${file} debe incluir la fase ${phase}`);
    }
    assert.ok(/`1dba99e`/.test(text) && /`4075f12`/.test(text) && /`7a3744f`/.test(text), `${file} debe referenciar commits de fases 4, 4b y 4i`);
  }
});

// ---------------------------------------------------------------------------
// Fase 4k
// ---------------------------------------------------------------------------

test('regresion fase 4k (F-30): snort-health ignora 2147946720 solo con watcher Running', () => {
  const root = path.resolve(__dirname, '..');
  const health = fs.readFileSync(path.join(root, 'scripts', 'snort-health.ps1'), 'utf8');
  assert.ok(health.includes('function Test-SnortTaskResultIgnored'), 'debe existir el helper de evaluacion');
  assert.ok(health.includes('Get-ScheduledTask -TaskName $name'), 'debe obtener el objeto tarea para leer State');
  assert.ok(health.includes('2147946720'), 'debe reconocer 0x800710E0 (2147946720)');
  assert.ok(/\$TaskState -eq 'Running'/.test(health), 'la excepcion exige State Running');
  assert.ok(health.includes("Test-SnortTaskResultIgnored -TaskName \$name -TaskState \$taskState -LastResult \$lastResult"), 'el bucle debe usar el helper');
});

test('regresion fase 4k (F-29): verify_snort.ps1 se despliega desde install_fortress y setup-snort', () => {
  const root = path.resolve(__dirname, '..');
  const installer = fs.readFileSync(path.join(root, 'scripts', 'install_fortress.ps1'), 'utf8');
  assert.ok(installer.includes("@{ Src = 'verify_snort.ps1'; Dst = 'verify_snort.ps1' }"), 'install_fortress debe incluir verify_snort.ps1 en extraDeployFiles');
  const setup = fs.readFileSync(path.join(root, 'scripts', 'setup-snort.ps1'), 'utf8');
  assert.ok(setup.includes("Get-SnortRevertPath -FileName 'verify_snort.ps1'"), 'setup-snort debe resolver verify_snort.ps1');
  assert.ok(setup.includes("Copy-SnortRevertIfNeeded -SourcePath $verifySrc -TargetDir $TargetDir -FileName 'verify_snort.ps1'"), 'setup-snort debe copiar verify_snort.ps1 a TargetDir');
  assert.ok(/Copy-SnortRevertIfNeeded -SourcePath \$verifySrc -TargetDir \$SnortDir -FileName 'verify_snort\.ps1'/.test(setup), 'setup-snort debe copiar verify_snort.ps1 a SnortDir');
  assert.ok(/function Get-SnortRevertPath \{\s*param\(\[string\]\$FileName = 'revert_snort\.ps1'\)/.test(setup), 'Get-SnortRevertPath debe aceptar FileName con revert_snort.ps1 por defecto');
});

test('regresion fase 4k (F-31): uninstall_fortress en scriptsToCopy y fuera de exclusiones de CI', () => {
  const root = path.resolve(__dirname, '..');
  const installer = fs.readFileSync(path.join(root, 'scripts', 'install_fortress.ps1'), 'utf8');
  const m = installer.match(/\$scriptsToCopy\s*=\s*@\(([\s\S]*?)\)/);
  assert.ok(m, 'debe existir $scriptsToCopy');
  assert.ok(m[1].includes('"uninstall_fortress.ps1"'), '$scriptsToCopy debe incluir uninstall_fortress.ps1');
  const ci = fs.readFileSync(path.join(root, '.github', 'workflows', 'main.yml'), 'utf8');
  const ex = ci.match(/\$exclusions\s*=\s*@\(([\s\S]*?)\)/);
  assert.ok(ex, 'debe existir $exclusions');
  assert.ok(!ex[1].includes('uninstall_fortress.ps1'), 'uninstall_fortress.ps1 no debe estar en $exclusions');
  assert.ok(/# F-29\/F-31:[^\r\n]*\n\s*'install_fortress\.ps1', # F-29\/F-31:/.test(ci) || /'install_fortress\.ps1', # F-29\/F-31:[^\r\n]*(?:\r?\n|$)/.test(ci), 'install_fortress.ps1 debe seguir excluido con comentario justificativo');
});

test('regresion fase 4k (F-16): nftables bloquea DoH IPv6 en 443 TCP/UDP', () => {
  const root = path.resolve(__dirname, '..');
  const sh = fs.readFileSync(path.join(root, 'scripts', 'linux', 'nftables-fortress.sh'), 'utf8');
  assert.ok(/DOH_IPS_V6="[^"]*2606:4700:4700::1111/.test(sh), 'debe declarar DOH_IPS_V6');
  assert.ok(sh.includes('ip6 daddr { ${DOH_IPS_V6} } tcp dport 443 drop'), 'debe bloquear TCP 443 a DoH IPv6');
  assert.ok(sh.includes('ip6 daddr { ${DOH_IPS_V6} } udp dport 443 drop'), 'debe bloquear UDP 443 a DoH IPv6');
});

test('regresion fase 4k (F-32/F-34/F-10): PSSA sin exclusion InvokeExpression, rotate-upstream avisa, watchdog backoff', () => {
  const root = path.resolve(__dirname, '..');
  const settings = fs.readFileSync(path.join(root, 'PSScriptAnalyzerSettings.psd1'), 'utf8');
  assert.ok(!settings.includes('PSAvoidUsingInvokeExpression'), 'PSSA no debe excluir PSAvoidUsingInvokeExpression');
  const rotate = fs.readFileSync(path.join(root, 'scripts', 'rotate-upstream.ps1'), 'utf8');
  const warnCount = (rotate.match(/Write-Warning \('No se pudo escribir upstream-rotation\.state\.json: ' \+ \$_\.Exception\.Message\)/g) || []).length;
  assert.strictEqual(warnCount, 2, 'ambos catch de estado deben avisar con Write-Warning');
  assert.ok(!/^\s*\} catch \{ \}\s*$/m.test(rotate), 'no debe quedar catch { } vacio en el flujo de estado');
  const wd = fs.readFileSync(path.join(root, 'scripts', 'watchdog.ps1'), 'utf8');
  assert.ok(wd.includes('[Math]::Min(720, [int](180 * [Math]::Pow(2, [Math]::Max(0, $script:snortNotifyRetries - 1))))'), 'debe aplicar backoff exponencial 180/360/720');
  assert.ok(wd.includes('-lt $backoffSec'), 'coolingNotify debe usar $backoffSec');
  assert.ok(wd.includes('$maxRetries = 3') && wd.includes('SNORT_NOTIFY_FAILED'), 'debe conservar tope y alerta');
});

test('regresion fase 4k (F-19 comportamiento): F-30, F-29 y F-04 sin Admin', { skip: process.platform !== 'win32' }, () => {
  const fixture = path.join(__dirname, 'fixtures', 'fase4k_behavior.ps1');
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', fixture], { encoding: 'utf8', timeout: 90000 });
  assert.strictEqual(r.status, 0, (r.stdout || '') + (r.stderr || ''));
  assert.match(r.stdout || '', /ALL_PHASE4K_BEHAVIOR_OK/);
});
