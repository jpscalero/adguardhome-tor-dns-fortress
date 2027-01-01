#!/usr/bin/env node
/*
 * Puente DNS-over-HTTPS sobre SOCKS5 (Tor) para AdGuard Home.
 *
 * AdGuard Home no puede enviar sus upstreams DNS por SOCKS5: `http_proxy`
 * solo cubre su cliente HTTP (listas, actualizaciones), no dnsproxy. Este
 * proceso recibe DNS normal en 127.0.0.1:5336 (UDP y TCP), lo empaqueta como
 * DoH y lo envia a un resolver por 127.0.0.1:9050. Ni AdGuard ni este puente
 * resuelven nombres fuera de Tor: el destino es una IP fija y el TLS se
 * valida contra el nombre del certificado.
 *
 * Quad9 retiro HTTP/1.1 de su DoH el 15/12/2025. Por eso este puente habla
 * HTTP/2 (ALPN h2) y, si un upstream falla, prueba el siguiente. Por defecto
 * usa Quad9 y Cloudflare como respaldo; ambos validan DNSSEC.
 *
 * Auto-reparacion (2026-12-26): timeouts acotados por intento, evict de la
 * sesion HTTP/2 ante timeouts/403/429/5xx, salud y cooldown por upstream,
 * hedging escalonado, rotacion reactiva de circuito Tor (circuitEpoch),
 * precalentamiento asincrono y recuperacion interna ante excepciones.
 * Nunca registra nombres de dominio.
 *
 * Solo usa modulos nativos de Node (sin dependencias).
 *
 * Uso:
 *   node doh-tor-bridge.js
 *   node doh-tor-bridge.js --listen-port 5336 --socks-port 9050
 *   node doh-tor-bridge.js --upstream https://1.1.1.1/dns-query --sni cloudflare-dns.com
 */
'use strict';

const crypto = require('crypto');
const dgram = require('dgram');
const fs = require('fs');
const http2 = require('http2');
const net = require('net');
const path = require('path');
const tls = require('tls');
const { URL } = require('url');

function parseArgs(argv) {
    const out = {};
    for (let i = 0; i < argv.length; i++) {
        const arg = argv[i];
        if (arg === '--help' || arg === '-h') {
            out.help = true;
            continue;
        }
        if (!arg.startsWith('--')) continue;
        const eq = arg.indexOf('=');
        let key;
        let value;
        if (eq !== -1) {
            key = arg.slice(2, eq);
            value = arg.slice(eq + 1);
        } else {
            key = arg.slice(2);
            if (i + 1 < argv.length && !argv[i + 1].startsWith('--')) {
                value = argv[++i];
            } else {
                value = true;
            }
        }
        key = key.replace(/-([a-z])/g, (_, c) => c.toUpperCase());
        out[key] = value;
    }
    return out;
}

const opts = parseArgs(process.argv.slice(2));

if (opts.help) {
    console.log([
        'Puente DNS-over-HTTPS sobre SOCKS5/Tor (HTTP/2)',
        '',
        '  --listen-host   127.0.0.1   Interfaz local (solo loopback)',
        '  --listen-port   5336        Puerto DNS local (UDP y TCP)',
        '  --socks-host    127.0.0.1   SOCKS5 de Tor (solo loopback)',
        '  --socks-port    9050        Puerto SOCKS5 de Tor',
        '  --upstream      URL[,URL]   DoH(s) de respaldo; por defecto Quad9 + Cloudflare',
        '  --sni           nombre      SNI para todos los upstreams (opcional)',
        '  --timeout       10500       Timeout total por consulta (ms)',
        '  --upstream-timeout 7000     Timeout por intento y upstream (3500..10000 ms)',
        '  --hedge-delay-ms 3000       Retraso del intento en paralelo (0 desactiva)',
        '  --min-circuit-rotate-ms 30000  Espera minima entre rotaciones reactivas (ms)',
        '  --max-inflight  32          Consultas simultaneas maximas',
        '  --queue-limit   256         Consultas en cola antes de responder SERVFAIL',
        '  --padding-block 128         Bloque EDNS0 Padding RFC 8467 en bytes (0 desactiva)',
        '  --circuit-rotation-ms 600000  Rotacion IsolateSOCKSAuth en ms (0 desactiva)',
        '  --status-file   data/doh-bridge-status.json',
        '  --log-file      (vacio)     Archivo de log opcional (sin nombres de dominio)'
    ].join('\n'));
    process.exit(0);
}

function numberOpt(value, fallback) {
    if (value === undefined || value === null || value === true) return fallback;
    return Number(value);
}

function resolveBaseDir(dir) {
    if (process.env.FORTRESS_DIR) return process.env.FORTRESS_DIR;
    const isDeployed = fs.existsSync(path.join(dir, 'AdGuardHome.exe')) ||
        fs.existsSync(path.join(dir, 'AdGuardHome.yaml'));
    return isDeployed ? dir : path.resolve(dir, '..');
}

const BASE_DIR = resolveBaseDir(__dirname);
const LISTEN_HOST = String(opts.listenHost || '127.0.0.1');
const LISTEN_PORT = Number(opts.listenPort || 5336);
const SOCKS_HOST = String(opts.socksHost || '127.0.0.1');
const SOCKS_PORT = Number(opts.socksPort || 9050);
const TIMEOUT_MS = numberOpt(opts.timeout, 10500);
const UPSTREAM_TIMEOUT_MS = numberOpt(opts.upstreamTimeout, 7000);
const HEDGE_DELAY_MS = numberOpt(opts.hedgeDelayMs, 3000);
const MIN_CIRCUIT_ROTATE_MS = numberOpt(opts.minCircuitRotateMs, 30000);
const MAX_INFLIGHT = Number(opts.maxInflight || 32);
const QUEUE_LIMIT = Number(opts.queueLimit || 256);
const PADDING_BLOCK = opts.paddingBlock !== undefined ? Number(opts.paddingBlock) : 128;
const CIRCUIT_ROTATION_MS = opts.circuitRotationMs !== undefined ? Number(opts.circuitRotationMs) : 600000;
const SESSION_IDLE_MS = 55000;
const ISOLATION_SEED = crypto.randomBytes(16);
const LOG_FILE = String(opts.logFile || '');
const STATUS_FILE = String(opts.statusFile || path.join(BASE_DIR, 'data', 'doh-bridge-status.json'));
const PERSIST_STATUS = require.main === module || opts.statusFile !== undefined;
// Enrutado adaptativo UCB1 opt-in (defecto 0: orden clasico por EWMA).
const DOH_ADAPTIVE_ROUTING = ['1', 'true', 'yes', 'on'].includes(
    String(process.env.DOH_ADAPTIVE_ROUTING || '0').trim().toLowerCase()
);

// Salud y cooldown de upstreams (bug 3).
const BACKOFF_MS = [15000, 30000, 60000, 120000, 180000];
const HTTP_BLOCK_COOLDOWN_MS = 600000;
const HTTP_BLOCK_TOTAL_COOLDOWN_MS = 120000;
const HTTP_BLOCK_WINDOW_MS = 60000;
const ALL_TIMEOUT_COOLDOWN_CAP_MS = 20000;
const EWMA_ALPHA = 0.3;

const DEFAULT_UPSTREAMS = [
    { url: 'https://9.9.9.9/dns-query', sni: 'dns.quad9.net' },
    { url: 'https://149.112.112.112/dns-query', sni: 'dns.quad9.net' },
    { url: 'https://1.1.1.1/dns-query', sni: 'cloudflare-dns.com' },
    { url: 'https://1.0.0.1/dns-query', sni: 'cloudflare-dns.com' }
];

const SNI_BY_HOST = {
    '9.9.9.9': 'dns.quad9.net',
    '149.112.112.112': 'dns.quad9.net',
    '1.1.1.1': 'cloudflare-dns.com',
    '1.0.0.1': 'cloudflare-dns.com',
    '94.140.14.14': 'dns.adguard-dns.com',
    '94.140.14.15': 'dns.adguard-dns.com'
};

// Consulta DNS de precalentamiento: NS de la raiz (qname = 0x00). No es un dominio de usuario.
const WARMUP_QUERY = Buffer.from('0000010000010000000000000000020001', 'hex');

function isLoopback(host) {
    return host === '127.0.0.1' || host === '::1' || host === 'localhost';
}

function failStartup(message) {
    console.error('[doh-tor-bridge] ' + message);
    process.exit(2);
}

if (!isLoopback(LISTEN_HOST)) failStartup('--listen-host debe ser loopback (127.0.0.1 o ::1).');
if (!isLoopback(SOCKS_HOST)) failStartup('--socks-host debe ser loopback (127.0.0.1 o ::1).');
if (!Number.isInteger(LISTEN_PORT) || LISTEN_PORT < 1 || LISTEN_PORT > 65535) failStartup('--listen-port invalido.');
if (!Number.isInteger(SOCKS_PORT) || SOCKS_PORT < 1 || SOCKS_PORT > 65535) failStartup('--socks-port invalido.');
if (!Number.isInteger(TIMEOUT_MS) || TIMEOUT_MS < 2000) failStartup('--timeout invalido (minimo 2000 ms).');
if (!Number.isInteger(UPSTREAM_TIMEOUT_MS) || UPSTREAM_TIMEOUT_MS < 3500 || UPSTREAM_TIMEOUT_MS > 10000) {
    failStartup('--upstream-timeout invalido (entero 3500..10000 ms).');
}
if (!Number.isInteger(HEDGE_DELAY_MS) || HEDGE_DELAY_MS < 0) {
    failStartup('--hedge-delay-ms invalido (entero >= 0).');
}
if (!Number.isInteger(MIN_CIRCUIT_ROTATE_MS) || MIN_CIRCUIT_ROTATE_MS < 0) {
    failStartup('--min-circuit-rotate-ms invalido (entero >= 0).');
}
if (!Number.isInteger(MAX_INFLIGHT) || MAX_INFLIGHT < 1) failStartup('--max-inflight invalido.');
if (!Number.isInteger(QUEUE_LIMIT) || QUEUE_LIMIT < 1) failStartup('--queue-limit invalido.');
if (!Number.isInteger(PADDING_BLOCK) || PADDING_BLOCK < 0 || PADDING_BLOCK > 512) {
    failStartup('--padding-block invalido (entero 0..512).');
}
if (!Number.isInteger(CIRCUIT_ROTATION_MS) || CIRCUIT_ROTATION_MS < 0) {
    failStartup('--circuit-rotation-ms invalido (entero >= 0).');
}

const rawUpstreamOpt = opts.upstream || process.env.DOH_UPSTREAMS || process.env.DOH_BRIDGE_UPSTREAMS;
const rawUpstreams = rawUpstreamOpt
    ? String(rawUpstreamOpt).split(',').map((s) => s.trim()).filter(Boolean)
    : DEFAULT_UPSTREAMS.map((u) => u.url);

function makeHealth() {
    return {
        failures: 0,
        consecutiveFailures: 0,
        http403Count: 0,
        cooldownUntil: 0,
        ewmaLatencyMs: null,
        lastSuccessAt: null,
        lastFailureAt: null,
        lastError: null,
        last403At: 0,
        ucbPulls: 0,
        ucbReward: 0
    };
}

const upstreams = [];
for (const raw of rawUpstreams) {
    let parsed;
    try {
        parsed = new URL(raw);
    } catch (err) {
        failStartup('Upstream invalido: ' + raw);
    }
    if (parsed.protocol !== 'https:') failStartup('El upstream debe ser https://: ' + raw);
    if (net.isIP(parsed.hostname) !== 4) {
        failStartup('El upstream debe usar una IPv4 fija (evita resolver nombres fuera de Tor): ' + raw);
    }
    if (parsed.username || parsed.password) failStartup('El upstream no debe llevar credenciales.');
    const sni = String(opts.sni || SNI_BY_HOST[parsed.hostname] || '').trim();
    if (!sni || net.isIP(sni)) {
        failStartup('Falta un SNI valido para ' + parsed.hostname + '. Usa --sni nombre-del-certificado.');
    }
    upstreams.push({
        host: parsed.hostname,
        port: Number(parsed.port || 443),
        path: parsed.pathname + parsed.search,
        sni,
        raw,
        health: makeHealth()
    });
}
if (upstreams.length === 0) failStartup('No hay upstreams configurados.');

let lastLogKey = '';
let lastLogAt = 0;

function log(message, key) {
    const now = Date.now();
    if (key && key === lastLogKey && (now - lastLogAt) < 30000) return;
    lastLogKey = key || '';
    lastLogAt = now;
    const line = '[' + new Date().toISOString() + '] ' + message;
    console.log(line);
    if (!LOG_FILE) return;
    try {
        fs.appendFileSync(LOG_FILE, line + '\n', 'utf8');
    } catch (err) {
        // El log no debe tumbar el resolutor.
    }
}

function sanitizeError(err) {
    const raw = err && err.message ? err.message : String(err || 'error desconocido');
    return String(raw).replace(/[\r\n]+/g, ' ').slice(0, 200);
}

if (LOG_FILE) {
    try {
        if (fs.statSync(LOG_FILE).size > 2 * 1024 * 1024) {
            const oldLog = LOG_FILE + '.old';
            if (fs.existsSync(oldLog)) fs.unlinkSync(oldLog);
            fs.renameSync(LOG_FILE, oldLog);
        }
    } catch (err) {
        // El archivo aun no existe.
    }
}

const startedAt = new Date().toISOString();
const status = {
    pid: process.pid,
    startedAt,
    listen: LISTEN_HOST + ':' + LISTEN_PORT,
    socks: SOCKS_HOST + ':' + SOCKS_PORT,
    protocol: 'h2',
    upstreams: upstreams.map((u) => u.raw + ' (sni=' + u.sni + ')'),
    timeoutMs: TIMEOUT_MS,
    upstreamTimeoutMs: UPSTREAM_TIMEOUT_MS,
    hedgeDelayMs: HEDGE_DELAY_MS,
    minCircuitRotateMs: MIN_CIRCUIT_ROTATE_MS,
    adaptiveRouting: DOH_ADAPTIVE_ROUTING,
    circuitEpoch: 0,
    lastCircuitRotateAt: null,
    lastCircuitRotateReason: null,
    upstreamHealth: [],
    totalQueries: 0,
    successes: 0,
    failures: 0,
    consecutiveFailures: 0,
    inflight: 0,
    queue: 0,
    queueDrops: 0,
    recoveries: 0,
    lastRecoveryAt: null,
    warmup: null,
    lastSuccessAt: null,
    lastFailureAt: null,
    lastError: null,
    lastUpstream: null,
    updatedAt: startedAt
};
let lastStatusWrite = 0;

function upstreamHealthSnapshot() {
    const now = Date.now();
    return upstreams.map((u) => ({
        upstream: u.raw,
        failures: u.health.failures,
        consecutiveFailures: u.health.consecutiveFailures,
        http403Count: u.health.http403Count,
        cooldownUntil: u.health.cooldownUntil > 0 ? new Date(u.health.cooldownUntil).toISOString() : null,
        cooldownRemainingMs: Math.max(0, u.health.cooldownUntil - now),
        ewmaLatencyMs: u.health.ewmaLatencyMs,
        lastSuccessAt: u.health.lastSuccessAt,
        lastFailureAt: u.health.lastFailureAt,
        lastError: u.health.lastError
    }));
}

function writeStatus(force) {
    status.circuitEpoch = circuitEpoch;
    status.lastCircuitRotateAt = lastCircuitRotateAt > 0 ? new Date(lastCircuitRotateAt).toISOString() : null;
    status.lastCircuitRotateReason = lastCircuitRotateReason;
    status.upstreamHealth = upstreamHealthSnapshot();
    const now = Date.now();
    if (!force && (now - lastStatusWrite) < 1000) return;
    lastStatusWrite = now;
    status.updatedAt = new Date().toISOString();
    if (!PERSIST_STATUS) return;
    const serialized = JSON.stringify(status, null, 2);
    const tmp = STATUS_FILE + '.' + process.pid + '.tmp';
    try {
        fs.mkdirSync(path.dirname(STATUS_FILE), { recursive: true });
        fs.writeFileSync(tmp, serialized, 'utf8');
        try {
            fs.renameSync(tmp, STATUS_FILE);
        } catch (renameErr) {
            try { fs.unlinkSync(tmp); } catch (unlinkErr) { /* ignorar */ }
            fs.writeFileSync(STATUS_FILE, serialized, 'utf8');
        }
    } catch (err) {
        try { if (fs.existsSync(tmp)) fs.unlinkSync(tmp); } catch (unlinkErr) { /* ignorar */ }
        // El estado es diagnostico; no debe tumbar el puente.
    }
}

// Estado de rotacion reactiva de circuito (bug 5).
let circuitEpoch = 0;
let lastCircuitRotateAt = 0;
let lastCircuitRotateReason = null;
let circuitFailureStreak = 0;
let pendingRotateTimer = null;
let h403StormAt = 0;
let minCircuitRotateMs = MIN_CIRCUIT_ROTATE_MS;
let rotatingCircuit = false;
let lastCircuitRotateHr = 0n;

function encodeSocksHost(host) {
    const family = net.isIP(host);
    if (family === 4) {
        const parts = host.split('.').map(Number);
        return Buffer.from([0x01, parts[0], parts[1], parts[2], parts[3]]);
    }
    if (family === 6) {
        throw new Error('SOCKS5 IPv6 no soportado; usa un upstream IPv4.');
    }
    const name = Buffer.from(host, 'utf8');
    if (name.length > 255) throw new Error('Host SOCKS5 demasiado largo.');
    return Buffer.concat([Buffer.from([0x03, name.length]), name]);
}

// Retrocompatible: las llamadas con 4 argumentos usan circuitEpoch = 0.
function buildSocksIsolationAuth(destHost, nowMs = Date.now(), rotationMs = CIRCUIT_ROTATION_MS, seed = ISOLATION_SEED, epoch = 0) {
    if (!rotationMs || rotationMs <= 0) return null;
    const bucket = Math.floor(nowMs / rotationMs);
    const epochValue = Number.isInteger(epoch) && epoch > 0 ? epoch : 0;
    const username = ('fg-' + String(destHost || 'default')).slice(0, 64);
    const password = crypto.createHmac('sha256', seed)
        .update(String(destHost || 'default') + ':' + bucket + ':' + String(epochValue))
        .digest('hex')
        .slice(0, 24);
    return { username, password, bucket, circuitEpoch: epochValue };
}

function cancelledError() {
    const err = new Error('Intento cancelado.');
    err.cancelled = true;
    err.retryableOnFreshSession = false;
    return err;
}

function socksConnect(destHost, destPort, timeoutMs, onSocket, socksAuth, socksEndpoint) {
    return new Promise((resolve, reject) => {
        const proxyHost = (socksEndpoint && socksEndpoint.host) || SOCKS_HOST;
        const proxyPort = (socksEndpoint && socksEndpoint.port) || SOCKS_PORT;
        const socket = net.connect({ host: proxyHost, port: proxyPort });
        if (typeof onSocket === 'function') onSocket(socket);
        const useUserPass = Boolean(
            socksAuth &&
            typeof socksAuth.username === 'string' && socksAuth.username.length > 0 &&
            typeof socksAuth.password === 'string' && socksAuth.password.length > 0
        );
        let buffer = Buffer.alloc(0);
        let stage = 'greeting';
        let settled = false;
        const timer = setTimeout(() => fail(new Error('Timeout SOCKS5.')), timeoutMs);

        function cleanup() {
            clearTimeout(timer);
            socket.removeListener('data', onData);
            socket.removeListener('error', onError);
            socket.removeListener('close', onClose);
        }
        function fail(err) {
            if (settled) return;
            settled = true;
            cleanup();
            if (err && typeof err === 'object') err.circuitFailure = true;
            socket.destroy();
            reject(err);
        }
        function onError(err) {
            fail(err);
        }
        function onClose() {
            fail(new Error('Socket SOCKS5 cerrado durante el handshake.'));
        }
        function sendConnectRequest() {
            const hostBuf = encodeSocksHost(destHost);
            const portBuf = Buffer.alloc(2);
            portBuf.writeUInt16BE(destPort, 0);
            socket.write(Buffer.concat([Buffer.from([0x05, 0x01, 0x00]), hostBuf, portBuf]));
        }
        function onData(chunk) {
            buffer = Buffer.concat([buffer, chunk]);
            try {
                if (stage === 'greeting') {
                    if (buffer.length < 2) return;
                    if (buffer[0] !== 0x05) throw new Error('Version SOCKS5 invalida.');
                    const chosenMethod = buffer[1];
                    buffer = buffer.subarray(2);
                    if (chosenMethod === 0x02 && useUserPass) {
                        const uBuf = Buffer.from(socksAuth.username, 'utf8').subarray(0, 255);
                        const pBuf = Buffer.from(socksAuth.password, 'utf8').subarray(0, 255);
                        stage = 'auth';
                        socket.write(Buffer.concat([
                            Buffer.from([0x01, uBuf.length]),
                            uBuf,
                            Buffer.from([pBuf.length]),
                            pBuf
                        ]));
                        if (buffer.length < 2) return;
                    } else if (chosenMethod === 0x00) {
                        stage = 'connect';
                        sendConnectRequest();
                        if (buffer.length < 4) return;
                    } else {
                        throw new Error('Tor rechazo los metodos SOCKS5 ofrecidos (codigo ' + chosenMethod + ').');
                    }
                }
                if (stage === 'auth') {
                    if (buffer.length < 2) return;
                    if (buffer[0] !== 0x01 || buffer[1] !== 0x00) {
                        throw new Error('Autenticacion SOCKS5 IsolateSOCKSAuth rechazada.');
                    }
                    buffer = buffer.subarray(2);
                    stage = 'connect';
                    sendConnectRequest();
                }
                if (stage === 'connect') {
                    if (buffer.length < 4) return;
                    if (buffer[0] !== 0x05) throw new Error('Respuesta SOCKS5 invalida.');
                    if (buffer[1] !== 0x00) throw new Error('SOCKS5 CONNECT rechazado (codigo ' + buffer[1] + ').');
                    const atyp = buffer[3];
                    let addrLen;
                    if (atyp === 0x01) addrLen = 4;
                    else if (atyp === 0x04) addrLen = 16;
                    else if (atyp === 0x03) {
                        if (buffer.length < 5) return;
                        addrLen = 1 + buffer[4];
                    } else {
                        throw new Error('SOCKS5 ATYP desconocido.');
                    }
                    const total = 4 + addrLen + 2;
                    if (buffer.length < total) return;
                    settled = true;
                    cleanup();
                    resolve(socket);
                }
            } catch (err) {
                fail(err);
            }
        }

        socket.on('connect', () => {
            socket.setNoDelay(true);
            if (useUserPass) {
                socket.write(Buffer.from([0x05, 0x02, 0x02, 0x00]));
            } else {
                socket.write(Buffer.from([0x05, 0x01, 0x00]));
            }
        });
        socket.on('data', onData);
        socket.on('error', onError);
        socket.on('close', onClose);
    });
}

function tlsConnect(socket, upstream, timeoutMs) {
    return new Promise((resolve, reject) => {
        let settled = false;
        const timer = setTimeout(() => {
            if (settled) return;
            settled = true;
            socket.destroy();
            const err = new Error('Timeout TLS.');
            err.circuitFailure = true;
            reject(err);
        }, timeoutMs);
        const secure = tls.connect({
            socket,
            servername: upstream.sni,
            rejectUnauthorized: true,
            ALPNProtocols: ['h2']
        }, () => {
            if (settled) return;
            settled = true;
            clearTimeout(timer);
            if (!secure.authorized) {
                secure.destroy();
                const err = new Error('Certificado TLS no valido.');
                err.circuitFailure = true;
                reject(err);
                return;
            }
            if (secure.alpnProtocol !== 'h2') {
                secure.destroy();
                const err = new Error('El upstream no negocio HTTP/2 (ALPN=' + secure.alpnProtocol + ').');
                err.circuitFailure = true;
                reject(err);
                return;
            }
            resolve(secure);
        });
        secure.on('error', (err) => {
            if (settled) return;
            settled = true;
            clearTimeout(timer);
            if (err && typeof err === 'object') err.circuitFailure = true;
            reject(err);
        });
    });
}

const sessionPool = new Map();

function evictUpstreamSession(upstream, entry, forceDestroy) {
    if (!entry) return;
    if (entry.idleTimer) {
        clearTimeout(entry.idleTimer);
        entry.idleTimer = null;
    }
    if (sessionPool.get(upstream.raw) === entry) {
        sessionPool.delete(upstream.raw);
    }
    if (entry.session) {
        try {
            if (forceDestroy) {
                if (!entry.session.destroyed) entry.session.destroy();
            } else if (!entry.session.closed && !entry.session.destroyed) {
                entry.session.close();
            }
        } catch (err) { /* ya cerrado */ }
    }
    const destroySockets = () => {
        if (entry.secure && !entry.secure.destroyed) entry.secure.destroy();
        if (entry.socket && !entry.socket.destroyed) entry.socket.destroy();
    };
    if (forceDestroy) {
        destroySockets();
    } else if (entry.connectingPromise) {
        // No cortar un handshake SOCKS5/TLS en curso: esperar a que termine o caduque.
        const pending = entry.connectingPromise;
        const t = setTimeout(destroySockets, Math.max(TIMEOUT_MS, 2000));
        if (t.unref) t.unref();
        const finish = () => {
            clearTimeout(t);
            destroySockets();
        };
        pending.then(finish, finish);
    } else {
        const t = setTimeout(destroySockets, 2000);
        if (t.unref) t.unref();
    }
}

function touchIdleTimer(upstream, entry) {
    if (entry.idleTimer) clearTimeout(entry.idleTimer);
    entry.idleTimer = setTimeout(() => {
        evictUpstreamSession(upstream, entry, false);
    }, SESSION_IDLE_MS);
    if (entry.idleTimer.unref) entry.idleTimer.unref();
}

function closeAllSessions() {
    for (const [raw, entry] of Array.from(sessionPool.entries())) {
        evictUpstreamSession({ raw }, entry, true);
    }
}

function withCallerTimeout(promise, timeoutMs, message) {
    return new Promise((resolve, reject) => {
        let settled = false;
        const timer = setTimeout(() => {
            if (settled) return;
            settled = true;
            reject(new Error(message));
        }, timeoutMs);
        promise.then(
            (val) => {
                if (settled) return;
                settled = true;
                clearTimeout(timer);
                resolve(val);
            },
            (err) => {
                if (settled) return;
                settled = true;
                clearTimeout(timer);
                reject(err);
            }
        );
    });
}

async function getOrCreateSession(upstream, timeoutMs, attempt) {
    if (attempt && attempt.cancelled) throw cancelledError();
    const auth = buildSocksIsolationAuth(upstream.host, Date.now(), CIRCUIT_ROTATION_MS, ISOLATION_SEED, circuitEpoch);
    const existing = sessionPool.get(upstream.raw);
    const epochChanged = Boolean(
        existing &&
        existing.authEpoch !== undefined &&
        existing.authEpoch !== circuitEpoch
    );
    const bucketChanged = Boolean(
        existing &&
        auth &&
        existing.authBucket !== null &&
        existing.authBucket !== undefined &&
        existing.authBucket !== auth.bucket
    );
    if (epochChanged || bucketChanged) {
        evictUpstreamSession(upstream, existing, false);
    } else {
        if (existing && existing.session && !existing.session.closed && !existing.session.destroyed &&
            existing.secure && !existing.secure.destroyed) {
            touchIdleTimer(upstream, existing);
            return { entry: existing, reused: true };
        }
        if (existing && existing.connectingPromise) {
            const readyEntry = await withCallerTimeout(existing.connectingPromise, timeoutMs, 'Timeout esperando sesion HTTP/2.');
            if (attempt && attempt.cancelled) throw cancelledError();
            touchIdleTimer(upstream, readyEntry);
            return { entry: readyEntry, reused: true };
        }
    }

    const entry = {
        session: null,
        secure: null,
        socket: null,
        connectingPromise: null,
        idleTimer: null,
        authBucket: auth ? auth.bucket : null,
        authEpoch: circuitEpoch
    };

    entry.connectingPromise = (async () => {
        const connectBudget = Math.max(1, timeoutMs);
        const connectDeadline = Date.now() + connectBudget;
        const rem = () => Math.max(1, connectDeadline - Date.now());
        let socket = null;
        let secure = null;
        try {
            socket = await socksConnect(upstream.host, upstream.port, rem(), (s) => { entry.socket = s; }, auth);
            secure = await tlsConnect(socket, upstream, rem());
            const session = http2.connect('https://' + upstream.sni, {
                createConnection: () => secure,
                settings: { enablePush: false }
            });
            entry.socket = socket;
            entry.secure = secure;
            entry.session = session;

            session.on('error', () => evictUpstreamSession(upstream, entry, true));
            session.on('frameError', () => evictUpstreamSession(upstream, entry, true));
            session.on('goaway', () => evictUpstreamSession(upstream, entry, false));
            session.on('close', () => evictUpstreamSession(upstream, entry, true));
            secure.on('error', () => evictUpstreamSession(upstream, entry, true));
            secure.on('close', () => evictUpstreamSession(upstream, entry, true));
            socket.on('error', () => evictUpstreamSession(upstream, entry, true));

            entry.connectingPromise = null;
            touchIdleTimer(upstream, entry);
            return entry;
        } catch (err) {
            entry.connectingPromise = null;
            if (err && typeof err === 'object' && (entry.draining || entry.evictedByRotation)) {
                err.rotationEvicted = true;
            }
            if (err && typeof err === 'object' && !err.circuitFailure) err.circuitFailure = true;
            if (secure && !secure.destroyed) secure.destroy();
            if (socket && !socket.destroyed) socket.destroy();
            evictUpstreamSession(upstream, entry, true);
            throw err;
        }
    })();
    // Evita que un rechazo tardio en segundo plano tras vencer withCallerTimeout
    // dispare process.on('unhandledRejection').
    entry.connectingPromise.catch(() => {});

    sessionPool.set(upstream.raw, entry);
    const readyEntry = await withCallerTimeout(entry.connectingPromise, timeoutMs, 'Timeout conectando sesion HTTP/2.');
    if (attempt && attempt.cancelled) throw cancelledError();
    return { entry: readyEntry, reused: false };
}

function h2PostOnSession(entry, upstream, query, timeoutMs, attempt) {
    return new Promise((resolve, reject) => {
        let settled = false;
        let request = null;
        let httpStatus = 0;
        let gotResponseHeaders = false;
        const chunks = [];
        const effectiveTimeout = Math.max(1, timeoutMs);
        const timer = setTimeout(() => {
            if (request) {
                try { request.close(http2.constants.NGHTTP2_CANCEL); } catch (err) { /* ya cerrado */ }
            }
            fail(new Error('Timeout DoH/HTTP2.'), true);
        }, effectiveTimeout);

        function cleanupStream() {
            clearTimeout(timer);
            if (request) {
                try { request.close(); } catch (err) { /* ya cerrado */ }
            }
        }
        function isEvictStatus(code) {
            return code === 403 || code === 429 || code >= 500;
        }
        function fail(err, evictSession) {
            if (settled) return;
            settled = true;
            cleanupStream();
            if (attempt && attempt.cancel === abort) attempt.cancel = null;
            if (err && typeof err === 'object' && (entry.draining || entry.evictedByRotation)) {
                err.rotationEvicted = true;
            }
            if (!gotResponseHeaders) {
                err.retryableOnFreshSession = true;
            }
            if (evictSession && !(err && err.rotationEvicted === true)) {
                evictUpstreamSession(upstream, entry, true);
            }
            reject(err);
        }
        function abort() {
            if (attempt) attempt.cancelled = true;
            if (settled) return;
            settled = true;
            clearTimeout(timer);
            if (request) {
                try { request.close(http2.constants.NGHTTP2_CANCEL); } catch (err) { /* ya cerrado */ }
            }
            reject(cancelledError());
        }
        function finish() {
            if (settled) return;
            settled = true;
            cleanupStream();
            if (attempt && attempt.cancel === abort) attempt.cancel = null;
            touchIdleTimer(upstream, entry);
            resolve(Buffer.concat(chunks));
        }

        if (attempt) {
            attempt.cancel = abort;
            if (attempt.cancelled) {
                settled = true;
                clearTimeout(timer);
                reject(cancelledError());
                return;
            }
        }

        if (!entry.session || entry.session.closed || entry.session.destroyed) {
            const staleErr = new Error('Sesion HTTP/2 cerrada.');
            staleErr.retryableOnFreshSession = true;
            evictUpstreamSession(upstream, entry, true);
            clearTimeout(timer);
            if (attempt && attempt.cancel === abort) attempt.cancel = null;
            reject(staleErr);
            return;
        }

        try {
            request = entry.session.request({
                ':method': 'POST',
                ':path': upstream.path,
                ':authority': upstream.sni,
                'content-type': 'application/dns-message',
                'accept': 'application/dns-message',
                'content-length': query.length
            });
        } catch (err) {
            fail(err, true);
            return;
        }

        request.on('response', (headers) => {
            gotResponseHeaders = true;
            httpStatus = Number(headers[':status']);
            if (httpStatus !== 200) {
                const err = new Error('DoH devolvio HTTP ' + httpStatus + '.');
                err.httpStatus = httpStatus;
                fail(err, isEvictStatus(httpStatus));
            }
        });
        request.on('data', (chunk) => {
            chunks.push(Buffer.from(chunk));
        });
        request.on('end', () => {
            if (settled) return;
            if (!gotResponseHeaders || httpStatus === 0) {
                fail(new Error('Stream HTTP/2 cerrado sin cabeceras de respuesta.'), true);
                return;
            }
            if (httpStatus !== 200) {
                const err = new Error('DoH devolvio HTTP ' + httpStatus + '.');
                err.httpStatus = httpStatus;
                fail(err, isEvictStatus(httpStatus));
                return;
            }
            if (chunks.length === 0) {
                fail(new Error('DoH devolvio una respuesta vacia.'), false);
                return;
            }
            finish();
        });
        request.on('close', () => {
            if (!settled) {
                const closeErr = !gotResponseHeaders
                    ? new Error('Stream HTTP/2 cerrado sin cabeceras de respuesta.')
                    : new Error('Stream HTTP/2 cerrado antes de completar respuesta.');
                fail(closeErr, !gotResponseHeaders);
            }
        });
        request.on('error', (err) => fail(err, true));
        request.setTimeout(effectiveTimeout, () => {
            try { request.close(http2.constants.NGHTTP2_CANCEL); } catch (err) { /* ya cerrado */ }
            fail(new Error('Timeout HTTP/2.'), true);
        });
        request.end(query);
    });
}

async function queryUpstream(upstream, query, deadline, attempt) {
    const effectiveDeadline = typeof deadline === 'number' ? deadline : (Date.now() + TIMEOUT_MS);
    const remaining = () => Math.max(0, effectiveDeadline - Date.now());
    const budget = () => Math.max(1, Math.min(UPSTREAM_TIMEOUT_MS, remaining()));
    if (remaining() <= 0) throw new Error('Timeout total de consulta agotado.');
    if (attempt && attempt.cancelled) throw cancelledError();
    const first = await getOrCreateSession(upstream, budget(), attempt);
    if (attempt && attempt.cancelled) throw cancelledError();
    try {
        return await h2PostOnSession(first.entry, upstream, query, budget(), attempt);
    } catch (err) {
        if (attempt && attempt.cancelled) throw err;
        if (first.reused && err && err.retryableOnFreshSession && remaining() >= 1500) {
            const stale = sessionPool.get(upstream.raw);
            if (stale === first.entry) evictUpstreamSession(upstream, stale, true);
            const fresh = await getOrCreateSession(upstream, budget(), attempt);
            if (attempt && attempt.cancelled) throw cancelledError();
            return await h2PostOnSession(fresh.entry, upstream, query, budget(), attempt);
        }
        throw err;
    }
}

function isCircuitFailure(err) {
    if (!err) return false;
    if (err.cancelled === true || err.rotationEvicted === true) return false;
    if (err.circuitFailure === true) return true;
    const msg = String(err.message || '');
    return /SOCKS5|TLS|ALPN|certificado|socket|ECONNRESET|EPIPE|sesion HTTP\/2|circuito|circuit/i.test(msg);
}

function recordSuccess(upstream, latencyMs) {
    const h = upstream.health;
    const now = Date.now();
    h.consecutiveFailures = 0;
    h.cooldownUntil = 0;
    h.lastSuccessAt = new Date(now).toISOString();
    h.lastError = null;
    if (typeof latencyMs === 'number' && latencyMs >= 0) {
        h.ewmaLatencyMs = h.ewmaLatencyMs === null
            ? Math.round(latencyMs)
            : Math.round(h.ewmaLatencyMs * (1 - EWMA_ALPHA) + latencyMs * EWMA_ALPHA);
    }
    circuitFailureStreak = 0;
    if (h403StormAt && (now - h403StormAt) > HTTP_BLOCK_TOTAL_COOLDOWN_MS) h403StormAt = 0;
    // UCB1: recompensa normalizada por latencia (1.0 = instantaneo, 0 = lento).
    if (typeof latencyMs === 'number' && latencyMs >= 0) {
        h.ucbPulls = (h.ucbPulls || 0) + 1;
        h.ucbReward = (h.ucbReward || 0) + (1 / (1 + latencyMs / 1000));
    }
}

function isHttpBlockActive(h, now) {
    return Boolean(h && h.last403At && (now - h.last403At) <= HTTP_BLOCK_COOLDOWN_MS && h.cooldownUntil > now);
}

function recordFailure(upstream, err) {
    if (err && (err.rotationEvicted === true || err.cancelled === true)) return;
    const now = Date.now();
    const h = upstream.health;
    const httpStatus = err && err.httpStatus ? Number(err.httpStatus) : 0;
    h.failures++;
    h.consecutiveFailures++;
    h.lastFailureAt = new Date(now).toISOString();
    h.lastError = sanitizeError(err);
    if (httpStatus === 403 || httpStatus === 429) {
        h.http403Count++;
        h.last403At = now;
        h.cooldownUntil = now + HTTP_BLOCK_COOLDOWN_MS;
        const all403 = upstreams.every((u) => u.health.last403At && (now - u.health.last403At) <= HTTP_BLOCK_WINDOW_MS);
        if (all403 && (!h403StormAt || (now - h403StormAt) > HTTP_BLOCK_TOTAL_COOLDOWN_MS)) {
            h403StormAt = now;
            for (const u of upstreams) u.health.cooldownUntil = now + HTTP_BLOCK_TOTAL_COOLDOWN_MS;
            log('WARN bloqueo HTTP ' + httpStatus + ' simultaneo en todos los upstreams; cooldown ' + HTTP_BLOCK_TOTAL_COOLDOWN_MS + ' ms.', 'http-block-all');
            requestCircuitRotation('http403-todos');
        }
    } else {
        const idx = Math.min(h.consecutiveFailures - 1, BACKOFF_MS.length - 1);
        h.cooldownUntil = now + BACKOFF_MS[idx];
        const allBlocked = upstreams.every((u) => u.health.cooldownUntil > now);
        const anyHttpBlock = upstreams.some((u) => isHttpBlockActive(u.health, now));
        if (allBlocked && !anyHttpBlock) {
            const cap = now + ALL_TIMEOUT_COOLDOWN_CAP_MS;
            for (const u of upstreams) {
                if (u.health.cooldownUntil > cap) u.health.cooldownUntil = cap;
            }
        }
    }
    if (isCircuitFailure(err)) {
        circuitFailureStreak++;
        if (circuitFailureStreak >= 2) {
            requestCircuitRotation('fallos-conexion');
        }
    }
}

function ucbScore(upstream, totalPulls) {
    const h = upstream.health;
    const pulls = h.ucbPulls || 0;
    if (pulls === 0) return Number.POSITIVE_INFINITY;
    const avg = (h.ucbReward || 0) / pulls;
    const exploration = Math.sqrt((2 * Math.log(Math.max(totalPulls, 1))) / pulls);
    return avg + exploration;
}

function orderedUpstreams(now = Date.now()) {
    const healthy = upstreams.filter((u) => !(u.health.cooldownUntil > now));
    if (healthy.length > 0) {
        if (DOH_ADAPTIVE_ROUTING) {
            const totalPulls = upstreams.reduce((sum, u) => sum + (u.health.ucbPulls || 0), 0);
            return healthy.slice().sort((a, b) => {
                const sa = ucbScore(a, totalPulls);
                const sb = ucbScore(b, totalPulls);
                if (sa !== sb) return sb - sa;
                return upstreams.indexOf(a) - upstreams.indexOf(b);
            });
        }
        return healthy.slice().sort((a, b) => {
            const ea = a.health.ewmaLatencyMs === null ? Number.POSITIVE_INFINITY : a.health.ewmaLatencyMs;
            const eb = b.health.ewmaLatencyMs === null ? Number.POSITIVE_INFINITY : b.health.ewmaLatencyMs;
            if (ea !== eb) return ea - eb;
            return upstreams.indexOf(a) - upstreams.indexOf(b);
        });
    }
    return upstreams.slice().sort((a, b) => {
        const diff = a.health.cooldownUntil - b.health.cooldownUntil;
        if (diff !== 0) return diff;
        return upstreams.indexOf(a) - upstreams.indexOf(b);
    });
}

function rotateCircuit(reason, trigger) {
    if (rotatingCircuit) return false;
    const hrtimeNow = process.hrtime.bigint();
    const elapsedMs = lastCircuitRotateHr > 0n
        ? Number((hrtimeNow - lastCircuitRotateHr) / 1000000n)
        : Number.POSITIVE_INFINITY;
    if (minCircuitRotateMs > 0 && elapsedMs < minCircuitRotateMs) {
        return false;
    }
    rotatingCircuit = true;
    try {
        if (pendingRotateTimer) {
            clearTimeout(pendingRotateTimer);
            pendingRotateTimer = null;
        }
        const now = Date.now();
        circuitEpoch++;
        lastCircuitRotateAt = now;
        lastCircuitRotateHr = hrtimeNow;
        lastCircuitRotateReason = reason;
        circuitFailureStreak = 0;
        for (const u of upstreams) {
            if (!u.health || u.health.cooldownUntil <= now) continue;
            if (!isHttpBlockActive(u.health, now)) u.health.cooldownUntil = 0;
        }
        for (const [raw, entry] of Array.from(sessionPool.entries())) {
            if (!entry) continue;
            entry.draining = true;
            entry.evictedByRotation = true;
            if (entry.session && typeof entry.session === 'object') {
                entry.session.draining = true;
                entry.session.evictedByRotation = true;
            }
            try { evictUpstreamSession({ raw }, entry, false); } catch (err) { /* ignorar */ }
        }
        const elapsedLabel = Number.isFinite(elapsedMs) ? String(Math.round(elapsedMs)) : 'inf';
        log('INFO Rotacion reactiva de circuito Tor (epoch=' + circuitEpoch + ', motivo=' + reason +
            ') pid=' + process.pid + ' trigger=' + (trigger || reason) + ' elapsedMs=' + elapsedLabel,
            'circuit-rotate:' + circuitEpoch);
        writeStatus(true);
        return true;
    } finally {
        rotatingCircuit = false;
    }
}

function requestCircuitRotation(reason, trigger) {
    if (rotatingCircuit) return false;
    const hrtimeNow = process.hrtime.bigint();
    const elapsedMs = lastCircuitRotateHr > 0n
        ? Number((hrtimeNow - lastCircuitRotateHr) / 1000000n)
        : Number.POSITIVE_INFINITY;
    if (minCircuitRotateMs > 0 && elapsedMs < minCircuitRotateMs) {
        if (!pendingRotateTimer) {
            const wait = Math.max(1, Math.ceil(minCircuitRotateMs - elapsedMs));
            pendingRotateTimer = setTimeout(() => {
                pendingRotateTimer = null;
                if (rotatingCircuit) return;
                const elapsedNow = lastCircuitRotateHr > 0n
                    ? Number((process.hrtime.bigint() - lastCircuitRotateHr) / 1000000n)
                    : Number.POSITIVE_INFINITY;
                if (minCircuitRotateMs > 0 && elapsedNow < minCircuitRotateMs) return;
                rotateCircuit(reason, trigger);
            }, wait);
            if (pendingRotateTimer.unref) pendingRotateTimer.unref();
        }
        return false;
    }
    return rotateCircuit(reason, trigger);
}

function normalizeDnsResponseId(query, response) {
    if (!Buffer.isBuffer(query) || !Buffer.isBuffer(response)) return response;
    if (query.length < 12 || response.length < 12) return response;
    const queryId = query.readUInt16BE(0);
    if (response.readUInt16BE(0) === queryId) return response;
    const copy = Buffer.from(response);
    copy.writeUInt16BE(queryId, 0);
    return copy;
}

function padDnsQuery(query, blockSize = PADDING_BLOCK) {
    if (!Buffer.isBuffer(query) || query.length < 12 || !blockSize || blockSize <= 0 || query.length > 1408) {
        return query;
    }
    const flags = query.readUInt16BE(2);
    const qdCount = query.readUInt16BE(4);
    const anCount = query.readUInt16BE(6);
    const nsCount = query.readUInt16BE(8);
    const arCount = query.readUInt16BE(10);

    // Solo consultas estandar (QR=0, OPCODE=0, sin respuestas/autoridad previas)
    if ((flags & 0x8000) !== 0 || (flags & 0x7800) !== 0 || qdCount < 1 || anCount !== 0 || nsCount !== 0) {
        return query;
    }

    let offset = 12;
    for (let i = 0; i < qdCount; i++) {
        while (true) {
            if (offset >= query.length) return query;
            const len = query[offset];
            if (len === 0) {
                offset += 1;
                break;
            }
            if ((len & 0xc0) !== 0) return query;
            if (offset + 1 + len >= query.length) return query;
            offset += 1 + len;
        }
        if (offset + 4 > query.length) return query;
        offset += 4;
    }

    if (arCount === 0 && offset === query.length) {
        const baseLen = query.length + 11 + 4;
        const rem = baseLen % blockSize;
        const padLen = rem === 0 ? 0 : (blockSize - rem);
        if (baseLen + padLen > 1408) return query;
        const out = Buffer.allocUnsafe(baseLen + padLen);
        query.copy(out, 0);
        out.writeUInt16BE(1, 10);
        // OPT RR: NAME=0x00, TYPE=41, CLASS=1232, TTL=0, RDLENGTH=(4+padLen)
        out[query.length] = 0x00;
        out.writeUInt16BE(41, query.length + 1);
        out.writeUInt16BE(1232, query.length + 3);
        out.writeUInt32BE(0, query.length + 5);
        out.writeUInt16BE(4 + padLen, query.length + 9);
        out.writeUInt16BE(12, query.length + 11);
        out.writeUInt16BE(padLen, query.length + 13);
        out.fill(0, query.length + 15);
        return out;
    }

    if (arCount === 1 && offset + 11 <= query.length && query[offset] === 0x00 && query.readUInt16BE(offset + 1) === 41) {
        const rdLen = query.readUInt16BE(offset + 9);
        if (offset + 11 + rdLen !== query.length) return query;
        let pos = offset + 11;
        while (pos < query.length) {
            if (pos + 4 > query.length) return query;
            const optCode = query.readUInt16BE(pos);
            const optLen = query.readUInt16BE(pos + 2);
            if (pos + 4 + optLen > query.length) return query;
            if (optCode === 12) return query;
            pos += 4 + optLen;
        }
        const baseLen = query.length + 4;
        const rem = baseLen % blockSize;
        const padLen = rem === 0 ? 0 : (blockSize - rem);
        if (baseLen + padLen > 1408) return query;
        const out = Buffer.allocUnsafe(baseLen + padLen);
        query.copy(out, 0);
        out.writeUInt16BE(rdLen + 4 + padLen, offset + 9);
        out.writeUInt16BE(12, query.length);
        out.writeUInt16BE(padLen, query.length + 2);
        out.fill(0, query.length + 4);
        return out;
    }

    return query;
}

let inflight = 0;
const queue = [];

// Hooks solo para pruebas de comportamiento (vacio en produccion).
const testHooks = {
    queryUpstream: null
};

function acquireSlot() {
    if (inflight >= MAX_INFLIGHT) return false;
    inflight++;
    status.inflight = inflight;
    return true;
}

function releaseSlot() {
    inflight = Math.max(0, inflight - 1);
    status.inflight = inflight;
}

// Hedging escalonado (bug 4) con presupuesto total TIMEOUT_MS y reintento acotado (bug 2).
function forward(query) {
    if (!Buffer.isBuffer(query) || query.length < 12) return Promise.reject(new Error('Consulta DNS demasiado corta.'));
    if (query.length > 65535) return Promise.reject(new Error('Consulta DNS demasiado grande.'));
    const wireQuery = padDnsQuery(query, PADDING_BLOCK);
    const deadline = Date.now() + TIMEOUT_MS;
    const candidates = orderedUpstreams();
    if (candidates.length === 0) return Promise.reject(new Error('No hay upstream disponible.'));
    const runner = testHooks.queryUpstream || queryUpstream;

    return new Promise((resolve, reject) => {
        let settled = false;
        let launched = 0;
        let pending = 0;
        let lastError = null;
        let hedgeTimer = null;
        let overallTimer = null;
        const attempts = [];

        function clearTimers() {
            if (hedgeTimer) { clearTimeout(hedgeTimer); hedgeTimer = null; }
            if (overallTimer) { clearTimeout(overallTimer); overallTimer = null; }
        }
        function releaseAttemptSlot(attempt) {
            if (attempt.extraSlot) {
                attempt.extraSlot = false;
                releaseSlot();
            }
        }
        function cancelLosers(winner) {
            for (const a of attempts) {
                if (a === winner || a.cancelled) continue;
                a.cancelled = true;
                if (typeof a.cancel === 'function') {
                    try { a.cancel(); } catch (err) { /* ignorar */ }
                }
                releaseAttemptSlot(a);
            }
        }
        function settleOk(winner, response) {
            if (settled) return;
            settled = true;
            clearTimers();
            cancelLosers(winner);
            status.lastUpstream = winner.upstream.raw;
            resolve(normalizeDnsResponseId(query, response));
        }
        function settleErr(err) {
            if (settled) return;
            settled = true;
            clearTimers();
            cancelLosers(null);
            reject(err || lastError || new Error('No hay upstream disponible.'));
        }
        function armHedge() {
            if (hedgeTimer) { clearTimeout(hedgeTimer); hedgeTimer = null; }
            if (HEDGE_DELAY_MS <= 0 || settled || launched >= candidates.length) return;
            const delay = Math.min(HEDGE_DELAY_MS, Math.max(1, deadline - Date.now()));
            hedgeTimer = setTimeout(() => {
                hedgeTimer = null;
                if (settled) return;
                if (launched >= candidates.length || pending <= 0) return;
                launchNext(true);
            }, delay);
            if (hedgeTimer.unref) hedgeTimer.unref();
        }
        function scheduleNext(delayMs) {
            if (hedgeTimer) { clearTimeout(hedgeTimer); hedgeTimer = null; }
            if (settled) return;
            if (launched >= candidates.length) {
                if (pending === 0) settleErr(lastError);
                return;
            }
            const result = launchNext(true);
            if (result === 'launched') { armHedge(); return; }
            if (result === 'wait') {
                hedgeTimer = setTimeout(() => {
                    hedgeTimer = null;
                    scheduleNext(0);
                }, delayMs || 50);
                if (hedgeTimer.unref) hedgeTimer.unref();
                return;
            }
            if (pending === 0) settleErr(lastError);
        }
        function launchNext(extra) {
            if (settled) return 'done';
            if (launched >= candidates.length) return 'done';
            if (extra && !acquireSlot()) return 'wait';
            const upstream = candidates[launched++];
            const attempt = {
                upstream,
                extraSlot: Boolean(extra),
                cancelled: false,
                cancel: null
            };
            attempts.push(attempt);
            pending++;
            const startedAt = Date.now();
            Promise.resolve()
                .then(() => runner(upstream, wireQuery, deadline, attempt))
                .then((response) => {
                    pending--;
                    if (settled || attempt.cancelled) { releaseAttemptSlot(attempt); return; }
                    releaseAttemptSlot(attempt);
                    recordSuccess(upstream, Date.now() - startedAt);
                    settleOk(attempt, response);
                }, (err) => {
                    pending--;
                    releaseAttemptSlot(attempt);
                    if (settled || attempt.cancelled) return;
                    recordFailure(upstream, err);
                    lastError = err;
                    log('WARN upstream ' + upstream.raw + ': ' + sanitizeError(err), 'upstream:' + upstream.raw + ':' + sanitizeError(err));
                    if (settled) return;
                    if (pending > 0) { armHedge(); return; }
                    scheduleNext(0);
                });
            return 'launched';
        }

        overallTimer = setTimeout(() => {
            settleErr(new Error('Timeout total de consulta.'));
        }, Math.max(1, TIMEOUT_MS + 250));
        if (overallTimer.unref) overallTimer.unref();
        const firstResult = launchNext(false);
        if (firstResult === 'wait') {
            scheduleNext(50);
        } else if (firstResult === 'launched') {
            armHedge();
        } else {
            settleErr(new Error('No hay upstream disponible.'));
        }
    });
}

function makeServfail(query) {
    if (!Buffer.isBuffer(query) || query.length < 12) return null;
    const response = Buffer.from(query);
    response[2] = (response[2] | 0x80) & 0xfb; // QR=1, AA=0, TC=0, RD se conserva
    response[3] = (response[3] & 0xf0) | 0x02; // RA=1, RCODE=SERVFAIL
    response.writeUInt16BE(0, 6);
    response.writeUInt16BE(0, 8);
    response.writeUInt16BE(0, 10);
    return response;
}

function schedule(task) {
    if (inflight >= MAX_INFLIGHT) {
        if (queue.length >= QUEUE_LIMIT) {
            status.queueDrops = (status.queueDrops || 0) + 1;
            log('WARN cola llena; consulta descartada.', 'queue-full');
            return false;
        }
        queue.push(task);
        status.queue = queue.length;
        writeStatus(false);
        return true;
    }
    inflight++;
    status.inflight = inflight;
    Promise.resolve()
        .then(task)
        .catch((err) => log('ERROR ' + sanitizeError(err), 'task:' + sanitizeError(err)))
        .finally(() => {
            releaseSlot();
            const next = queue.shift();
            status.queue = queue.length;
            writeStatus(false);
            if (next) schedule(next);
        });
    return true;
}

function sleep(ms) {
    return new Promise((resolve) => setTimeout(resolve, ms));
}

function probeTcp(host, port, timeoutMs) {
    return new Promise((resolve) => {
        let settled = false;
        const socket = net.connect({ host, port });
        const done = (ok) => {
            if (settled) return;
            settled = true;
            clearTimeout(timer);
            socket.removeAllListeners();
            socket.on('error', () => {});
            socket.destroy();
            resolve(ok);
        };
        const timer = setTimeout(() => done(false), timeoutMs);
        if (timer.unref) timer.unref();
        socket.once('connect', () => done(true));
        socket.once('error', () => done(false));
        socket.once('close', () => done(false));
    });
}

// Precalentamiento asincrono (bug 6): no bloquea los listeners y nunca tumba el proceso.
async function warmupTor() {
    status.warmup = { ok: false, torReady: false, at: new Date().toISOString(), upstream: null, error: null };
    let torReady = false;
    for (let i = 0; i < 120; i++) {
        if (await probeTcp(SOCKS_HOST, SOCKS_PORT, 500)) { torReady = true; break; }
        await sleep(500);
    }
    if (!torReady) {
        status.warmup = { ok: false, torReady: false, at: new Date().toISOString(), upstream: null, error: 'SOCKS5 no disponible' };
        log('WARN precalentamiento: SOCKS5 ' + SOCKS_HOST + ':' + SOCKS_PORT + ' no responde; el puente sigue escuchando.', 'warmup:notor');
        writeStatus(false);
        return;
    }
    const candidates = orderedUpstreams();
    if (candidates.length === 0) return;
    const target = candidates[0];
    const startedMs = Date.now();
    try {
        const deadline = Date.now() + TIMEOUT_MS;
        const response = await queryUpstream(target, WARMUP_QUERY, deadline, null);
        if (!Buffer.isBuffer(response) || response.length < 12) throw new Error('Respuesta de precalentamiento invalida.');
        recordSuccess(target, Date.now() - startedMs);
        status.warmup = { ok: true, torReady: true, at: new Date().toISOString(), upstream: target.raw, error: null };
        log('INFO precalentamiento OK en ' + target.raw + ' (' + (Date.now() - startedMs) + ' ms).', 'warmup:ok');
    } catch (err) {
        status.warmup = { ok: false, torReady: true, at: new Date().toISOString(), upstream: target.raw, error: sanitizeError(err) };
        log('WARN precalentamiento fallo en ' + target.raw + ': ' + sanitizeError(err), 'warmup:fail');
    }
    writeStatus(false);
}

// Recuperacion interna ante excepciones o saturacion (bug 7): sin dominios y sin salir.
function recoverFromFatal(kind, err) {
    const message = sanitizeError(err);
    try { log('WARN ' + kind + ': ' + message + '; recuperacion interna sin salir.', 'recover:' + kind); } catch (e) { /* ignorar */ }
    try { closeAllSessions(); } catch (e) { /* ignorar */ }
    try {
        queue.length = 0;
        inflight = 0;
        status.queue = 0;
        status.inflight = 0;
        status.recoveries = (status.recoveries || 0) + 1;
        status.lastRecoveryAt = new Date().toISOString();
        status.lastError = message;
        writeStatus(true);
    } catch (e) { /* ignorar */ }
}

function startBridgeServers() {
    let udpReady = false;
    let tcpReady = false;
    let warmupStarted = false;
    function maybeStartWarmup() {
        if (warmupStarted || !udpReady || !tcpReady) { return; }
        warmupStarted = true;
        setImmediate(() => {
            warmupTor().catch((err) => {
                log('WARN precalentamiento: ' + sanitizeError(err), 'warmup:err');
            });
        });
    }

    const udpServer = dgram.createSocket('udp4');
    udpServer.on('message', (message, remote) => {
        if (message.length < 12) return;
        status.totalQueries++;
        const accepted = schedule(async () => {
            try {
                const response = await forward(message);
                status.successes++;
                status.consecutiveFailures = 0;
                status.lastSuccessAt = new Date().toISOString();
                status.lastError = null;
                if (!udpServer.closed) udpServer.send(response, remote.port, remote.address);
            } catch (err) {
                status.failures++;
                status.consecutiveFailures++;
                status.lastFailureAt = new Date().toISOString();
                status.lastError = sanitizeError(err);
                log('ERROR UDP ' + sanitizeError(err), 'udp:' + sanitizeError(err));
                const servfail = makeServfail(message);
                if (servfail && !udpServer.closed) udpServer.send(servfail, remote.port, remote.address);
            } finally {
                writeStatus(false);
            }
        });
        if (!accepted) {
            const servfail = makeServfail(message);
            if (servfail && !udpServer.closed) udpServer.send(servfail, remote.port, remote.address);
        }
    });
    udpServer.on('error', (err) => {
        log('FATAL UDP ' + err.message, 'fatal:udp');
        process.exit(1);
    });
    udpServer.bind(LISTEN_PORT, LISTEN_HOST, () => {
        udpReady = true;
        log('DNS local escuchando en ' + LISTEN_HOST + ':' + LISTEN_PORT + ' (UDP, HTTP/2).');
        maybeStartWarmup();
    });

    const tcpServer = net.createServer((socket) => {
        let buffer = Buffer.alloc(0);
        socket.setTimeout(30000, () => socket.destroy());
        socket.on('error', () => {});
        socket.on('data', (chunk) => {
            buffer = Buffer.concat([buffer, chunk]);
            while (buffer.length >= 2) {
                const length = buffer.readUInt16BE(0);
                if (length === 0 || buffer.length < 2 + length) break;
                const query = Buffer.from(buffer.subarray(2, 2 + length));
                buffer = buffer.subarray(2 + length);
                status.totalQueries++;
                const accepted = schedule(async () => {
                    try {
                        const response = await forward(query);
                        status.successes++;
                        status.consecutiveFailures = 0;
                        status.lastSuccessAt = new Date().toISOString();
                        status.lastError = null;
                        if (socket.destroyed) return;
                        const framed = Buffer.alloc(2 + response.length);
                        framed.writeUInt16BE(response.length, 0);
                        response.copy(framed, 2);
                        socket.write(framed);
                    } catch (err) {
                        status.failures++;
                        status.consecutiveFailures++;
                        status.lastFailureAt = new Date().toISOString();
                        status.lastError = sanitizeError(err);
                        log('ERROR TCP ' + sanitizeError(err), 'tcp:' + sanitizeError(err));
                        if (!socket.destroyed) {
                            const servfail = makeServfail(query);
                            if (servfail) {
                                const framed = Buffer.alloc(2 + servfail.length);
                                framed.writeUInt16BE(servfail.length, 0);
                                servfail.copy(framed, 2);
                                socket.write(framed);
                            }
                        }
                    } finally {
                        writeStatus(false);
                    }
                });
                if (!accepted && !socket.destroyed) {
                    const servfail = makeServfail(query);
                    if (servfail) {
                        const framed = Buffer.alloc(2 + servfail.length);
                        framed.writeUInt16BE(servfail.length, 0);
                        servfail.copy(framed, 2);
                        socket.write(framed);
                    }
                }
            }
        });
    });
    tcpServer.on('error', (err) => {
        log('FATAL TCP ' + err.message, 'fatal:tcp');
        process.exit(1);
    });
    tcpServer.listen(LISTEN_PORT, LISTEN_HOST, () => {
        tcpReady = true;
        log('DNS local escuchando en ' + LISTEN_HOST + ':' + LISTEN_PORT + ' (TCP, HTTP/2).');
        maybeStartWarmup();
    });

    log('Puente DoH-over-Tor iniciado. SOCKS5 ' + SOCKS_HOST + ':' + SOCKS_PORT +
        '; upstreams: ' + upstreams.map((u) => u.raw + ' sni=' + u.sni).join(', '));
    writeStatus(true);

    function shutdown(signal) {
        log('Deteniendo por ' + signal + '.', 'shutdown:' + signal);
        try { if (pendingRotateTimer) clearTimeout(pendingRotateTimer); } catch (err) { /* ignorar */ }
        closeAllSessions();
        try { udpServer.close(); } catch (err) { /* ya cerrado */ }
        try { tcpServer.close(); } catch (err) { /* ya cerrado */ }
        writeStatus(true);
        process.exit(0);
    }
    process.on('SIGINT', () => shutdown('SIGINT'));
    process.on('SIGTERM', () => shutdown('SIGTERM'));
    process.on('SIGBREAK', () => shutdown('SIGBREAK'));
    process.on('uncaughtException', (err) => recoverFromFatal('uncaughtException', err));
    process.on('unhandledRejection', (err) => recoverFromFatal('unhandledRejection', err));
}

if (require.main === module) {
    startBridgeServers();
}

module.exports = {
    parseArgs,
    resolveBaseDir,
    isLoopback,
    encodeSocksHost,
    buildSocksIsolationAuth,
    socksConnect,
    tlsConnect,
    makeServfail,
    normalizeDnsResponseId,
    padDnsQuery,
    withCallerTimeout,
    getOrCreateSession,
    h2PostOnSession,
    queryUpstream,
    forward,
    sessionPool,
    closeAllSessions,
    evictUpstreamSession,
    upstreams,
    status,
    orderedUpstreams,
    ucbScore,
    recordFailure,
    recordSuccess,
    isAdaptiveRouting: () => DOH_ADAPTIVE_ROUTING,
    requestCircuitRotation,
    rotateCircuit,
    upstreamHealthSnapshot,
    recoverFromFatal,
    warmupTor,
    testHooks,
    makeHealth,
    BACKOFF_MS,
    DEFAULT_UPSTREAMS,
    WARMUP_QUERY,
    HTTP_BLOCK_COOLDOWN_MS,
    HTTP_BLOCK_TOTAL_COOLDOWN_MS,
    _setMinCircuitRotateMs: (ms) => { minCircuitRotateMs = Number(ms); },
    getCircuitState: () => ({
        circuitEpoch,
        lastCircuitRotateAt,
        lastCircuitRotateReason,
        circuitFailureStreak,
        pendingRotate: Boolean(pendingRotateTimer)
    })
};
