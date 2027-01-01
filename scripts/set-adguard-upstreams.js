#!/usr/bin/env node
/*
 * Ajusta los upstreams DNS de AdGuard Home por su API local.
 *
 * Evita editar AdGuardHome.yaml mientras el servicio lo tiene bloqueado.
 * Respeta el perfil DNS activo (tor / speed / censorship / privacy) y
 * resuelve ADGUARD_PASSWORD con DPAPI (LocalMachine) de forma fail-closed:
 * si DPAPI falla no se envia ninguna peticion HTTP ni se usa el texto cifrado.
 * La contrasena se lee de config/.env y NUNCA se imprime.
 *
 * Uso:
 *   node set-adguard-upstreams.js
 */
'use strict';

const fs = require('fs');
const http = require('http');
const path = require('path');
const { spawnSync } = require('child_process');

const DPAPI_PREFIX = 'DPAPI:';
const DPAPI_ENTROPY = 'AdGuardHome-Fortress-DPAPI-v1';
const PLACEHOLDER_RE = /^(cambia_esto|your_.*|change_.*|placeholder|changeme|tu_contrasena|__.*__)$/i;

const PROFILE_UPSTREAMS = {
    tor: ['127.0.0.1:5336', '[/onion/]127.0.0.1:5350'],
    speed: ['127.0.0.1:5336', '[/onion/]127.0.0.1:5350'],
    censorship: ['127.0.0.1:5336', '[/onion/]127.0.0.1:5350'],
    privacy: ['127.0.0.1:5335']
};

function getEnvPaths() {
    const isDeployed = fs.existsSync(path.join(__dirname, 'AdGuardHome.exe')) ||
        fs.existsSync(path.join(__dirname, 'AdGuardHome.yaml'));
    const baseDir = process.env.FORTRESS_DIR || (isDeployed ? __dirname : path.resolve(__dirname, '..'));
    return [
        process.env.ENV_FILE,
        path.join(baseDir, 'config', '.env'),
        path.join(baseDir, '.env'),
        'C:\\AdGuardHome\\config\\.env',
        'C:\\AdGuardHome\\.env'
    ].filter(Boolean);
}

// Parser linea a linea: una variable vacia NUNCA captura la linea siguiente.
function parseEnvText(text) {
    const env = {};
    for (const line of String(text || '').split(/\r?\n/)) {
        const trimmed = line.trim();
        if (!trimmed || trimmed.startsWith('#') || trimmed.startsWith(';')) continue;
        const m = /^[ \t]*([A-Za-z0-9_]+)[ \t]*=[ \t]*([^\r\n]*)$/.exec(line);
        if (!m) continue;
        let value = m[2].trim();
        if (value.length >= 2 && ((value.startsWith('"') && value.endsWith('"')) || (value.startsWith("'") && value.endsWith("'")))) {
            value = value.slice(1, -1);
        }
        env[m[1]] = value;
    }
    return env;
}

function loadEnv(paths) {
    const list = Array.isArray(paths) && paths.length > 0 ? paths : getEnvPaths();
    for (const file of list) {
        try {
            if (!fs.existsSync(file)) continue;
            return parseEnvText(fs.readFileSync(file, 'utf8'));
        } catch (err) {
            // Probar la siguiente ruta.
        }
    }
    return {};
}

function isPlaceholderSecret(value) {
    if (value == null) return true;
    const v = String(value).trim();
    return v.length === 0 || PLACEHOLDER_RE.test(v);
}

function decryptDpapiValue(rawVal) {
    const payload = String(rawVal || '').slice(DPAPI_PREFIX.length).trim();
    if (!payload || !/^[A-Za-z0-9+/=]+$/.test(payload)) {
        return { ok: false, code: 'DPAPI_PAYLOAD_INVALID', value: '' };
    }
    if (process.platform !== 'win32') {
        return { ok: false, code: 'DPAPI_UNAVAILABLE', value: '' };
    }
    const script = [
        "$ErrorActionPreference='Stop'",
        'Add-Type -AssemblyName System.Security',
        "$ent=[System.Text.Encoding]::ASCII.GetBytes('" + DPAPI_ENTROPY + "')",
        '$raw=[Convert]::FromBase64String($env:FORTRESS_DPAPI_PAYLOAD)',
        '$out=[System.Security.Cryptography.ProtectedData]::Unprotect($raw,$ent,[System.Security.Cryptography.DataProtectionScope]::LocalMachine)',
        '[Console]::Out.Write([System.Text.Encoding]::UTF8.GetString($out))'
    ].join('; ');
    const r = spawnSync('powershell.exe', ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-Command', script], {
        env: Object.assign({}, process.env, { FORTRESS_DPAPI_PAYLOAD: payload }),
        encoding: 'utf8',
        timeout: 20000,
        windowsHide: true
    });
    if (r.error || r.status !== 0 || !r.stdout) {
        return { ok: false, code: 'DPAPI_RESOLVE_FAILED', value: '' };
    }
    return { ok: true, code: 'OK', value: r.stdout };
}

function resolveSecret(rawVal) {
    if (rawVal == null) return { ok: false, code: 'MISSING', value: '' };
    const raw = String(rawVal).trim();
    if (!raw) return { ok: false, code: 'MISSING', value: '' };
    if (!raw.startsWith(DPAPI_PREFIX)) return { ok: true, code: 'OK', value: raw };
    return decryptDpapiValue(raw);
}

function desiredConfigForProfile(profileRaw) {
    const profile = String(profileRaw == null ? '' : profileRaw).trim().toLowerCase() || 'tor';
    if (!Object.prototype.hasOwnProperty.call(PROFILE_UPSTREAMS, profile)) return null;
    const loopback = profile === 'privacy' ? '127.0.0.1:5335' : '127.0.0.1:5336';
    return {
        profile,
        upstream_dns: PROFILE_UPSTREAMS[profile].slice(),
        bootstrap_dns: [loopback],
        fallback_dns: [],
        upstream_mode: 'parallel'
    };
}

function validateUpstream(value) {
    const s = String(value == null ? '' : value).trim();
    const m = /^(?:(\[\/onion\/\]))?(127\.0\.0\.1|\[::1\]|::1):(5335|5336|5350)$/.exec(s);
    if (!m) return false;
    if (m[1] && !s.endsWith(':5350')) return false;
    return true;
}

function validateUpstreams(list) {
    const arr = Array.isArray(list) ? list : [];
    const invalid = arr.filter((u) => !validateUpstream(u));
    return { ok: arr.length > 0 && invalid.length === 0, invalid };
}

function request(method, endpoint, body, cfg) {
    return new Promise((resolve, reject) => {
        let settled = false;
        const finish = (err, val) => {
            if (settled) return;
            settled = true;
            if (err) reject(err);
            else resolve(val);
        };
        if (!cfg || !cfg.authReady || isPlaceholderSecret(cfg.pass)) {
            finish(new Error('CREDENTIALS_NOT_READY: no se envia ninguna peticion HTTP sin credenciales resueltas.'));
            return;
        }
        const auth = Buffer.from(cfg.user + ':' + cfg.pass).toString('base64');
        const data = body ? JSON.stringify(body) : null;
        const headers = { Authorization: 'Basic ' + auth };
        if (data) {
            headers['Content-Type'] = 'application/json';
            headers['Content-Length'] = Buffer.byteLength(data);
        }
        const req = http.request({
            hostname: cfg.host,
            port: cfg.port,
            path: endpoint,
            method,
            headers,
            agent: new http.Agent({ keepAlive: false }),
            timeout: 10000
        }, (res) => {
            let text = '';
            res.on('data', (chunk) => { text += chunk; });
            res.on('aborted', () => {
                req.destroy();
                finish(new Error('Respuesta HTTP abortada por AdGuard Home.'));
            });
            res.on('error', (err) => {
                req.destroy();
                finish(err);
            });
            res.on('end', () => {
                if (res.statusCode >= 200 && res.statusCode < 300) {
                    try { finish(null, text ? JSON.parse(text) : {}); } catch (err) { finish(null, text); }
                } else {
                    finish(new Error('HTTP ' + res.statusCode + ': ' + text.slice(0, 300)));
                }
            });
        });
        req.on('error', (err) => {
            req.destroy();
            finish(err);
        });
        req.on('timeout', () => {
            req.destroy();
            finish(new Error('Timeout API AdGuard.'));
        });
        if (data) req.write(data);
        req.end();
    });
}

function sanitize(cfg) {
    return {
        upstream_dns: cfg.upstream_dns,
        bootstrap_dns: cfg.bootstrap_dns,
        fallback_dns: cfg.fallback_dns,
        upstream_mode: cfg.upstream_mode,
        enable_dnssec: cfg.enable_dnssec,
        port: cfg.port
    };
}

async function main() {
    const env = loadEnv(getEnvPaths());
    const desired = desiredConfigForProfile(process.env.DNS_PROFILE || env.DNS_PROFILE || 'tor');
    if (!desired) {
        console.error('ERROR: DNS_PROFILE no valido (use tor, speed, censorship o privacy).');
        return 2;
    }
    const upCheck = validateUpstreams(desired.upstream_dns);
    const bootCheck = validateUpstreams(desired.bootstrap_dns);
    if (!upCheck.ok || !bootCheck.ok) {
        console.error('ERROR: configuracion de upstreams no autorizada para el perfil ' + desired.profile + '.');
        return 2;
    }

    const host = String(process.env.AGH_HOST || env.AGH_HOST || '127.0.0.1').trim();
    if (!['127.0.0.1', '::1', 'localhost'].includes(host.toLowerCase())) {
        console.error('ERROR: AGH_HOST debe ser loopback (127.0.0.1, ::1 o localhost).');
        return 2;
    }
    const port = parseInt(process.env.AGH_PORT || env.AGH_PORT || '3000', 10);
    if (!Number.isInteger(port) || port < 1 || port > 65535) {
        console.error('ERROR: AGH_PORT no valido.');
        return 2;
    }
    const user = env.ADGUARD_USERNAME || process.env.ADGUARD_USERNAME || 'admin';

    const rawPass = env.ADGUARD_PASSWORD || process.env.ADGUARD_PASSWORD;
    const resolved = resolveSecret(rawPass);
    if (!resolved.ok) {
        if (resolved.code.startsWith('DPAPI')) {
            console.error('ERROR [' + resolved.code + ']: no se pudo descifrar ADGUARD_PASSWORD con DPAPI; no se envia ninguna peticion HTTP.');
            return 5;
        }
        console.error('Falta ADGUARD_PASSWORD valida en config/.env o en el entorno.');
        return 2;
    }
    if (isPlaceholderSecret(resolved.value)) {
        console.error('Falta ADGUARD_PASSWORD valida en config/.env o en el entorno.');
        return 2;
    }

    const cfg = { host, port, user, pass: resolved.value, authReady: true };
    try {
        const current = await request('GET', '/control/dns_info', null, cfg);
        console.log('Antes: ' + JSON.stringify(sanitize(current)));
        await request('POST', '/control/dns_config', {
            upstream_dns: desired.upstream_dns,
            bootstrap_dns: desired.bootstrap_dns,
            fallback_dns: desired.fallback_dns,
            upstream_mode: desired.upstream_mode
        }, cfg);
        const after = await request('GET', '/control/dns_info', null, cfg);
        const clean = sanitize(after);
        console.log('Despues: ' + JSON.stringify(clean));
        const upstreams = Array.isArray(clean.upstream_dns) ? clean.upstream_dns : [];
        const got = validateUpstreams(upstreams);
        if (!got.ok) {
            console.error('ERROR: quedan upstreams no autorizados: ' + got.invalid.join(', '));
            return 3;
        }
        const missing = desired.upstream_dns.filter((u) => !upstreams.includes(u));
        const unexpected = upstreams.filter((u) => !desired.upstream_dns.includes(u));
        if (missing.length > 0 || unexpected.length > 0) {
            console.error('ERROR: los upstreams activos no coinciden con el perfil ' + desired.profile + '.');
            return 4;
        }
        console.log('OK: perfil ' + desired.profile + ' con upstreams loopback autorizados.');
        return 0;
    } catch (err) {
        console.error('No se pudo actualizar AdGuard: ' + err.message);
        return 1;
    }
}

if (require.main === module) {
    main().then((code) => process.exit(code)).catch((err) => {
        console.error('No se pudo actualizar AdGuard: ' + err.message);
        process.exit(1);
    });
}

module.exports = {
    parseEnvText,
    loadEnv,
    isPlaceholderSecret,
    decryptDpapiValue,
    resolveSecret,
    desiredConfigForProfile,
    validateUpstream,
    validateUpstreams,
    PROFILE_UPSTREAMS,
    main
};
