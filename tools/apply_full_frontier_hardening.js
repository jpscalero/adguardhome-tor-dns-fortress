const fs = require('fs');
const path = require('path');

const ADGUARD_DIR = process.env.FORTRESS_DIR || 'C:\\AdGuardHome';
const CONFIG_PATH = process.env.CONFIG_PATH || path.join(ADGUARD_DIR, 'AdGuardHome.yaml');

if (!fs.existsSync(CONFIG_PATH)) {
  console.error(`❌ Error: Configuration file not found at ${CONFIG_PATH}`);
  process.exit(1);
}

let yaml = fs.readFileSync(CONFIG_PATH, 'utf8');

const certPath = path.join(ADGUARD_DIR, 'cert.pem').replace(/\\/g, '\\\\');
const keyPath = path.join(ADGUARD_DIR, 'key.pem').replace(/\\/g, '\\\\');

// 1. Enable Local TLS (DoH on 443, DoT on 853, DoQ on 853)
const newTls = [
  'tls:',
  '  enabled: true',
  '  server_name: "adguard.home"',
  '  force_https: false',
  '  port_https: 443',
  '  port_dns_over_tls: 853',
  '  port_dns_over_quic: 853',
  '  port_dnscrypt: 0',
  '  dnscrypt_config_file: ""',
  '  certificate_chain: ""',
  '  private_key: ""',
  `  certificate_path: "${certPath}"`,
  `  private_key_path: "${keyPath}"`,
  '  strict_sni_check: false'
].join('\n');
yaml = yaml.replace(/tls:[\s\S]*?querylog:/, newTls + '\nquerylog:');

// 2. Amnesic Querylog (1h interval, 500 items max in RAM)
yaml = yaml.replace(/interval: 6h/, 'interval: 1h');
yaml = yaml.replace(/size_memory: 2000/, 'size_memory: 500');

// 3. Enforce loopback bootstrap_dns and empty fallback_dns (fail-closed over Tor bridge)
const newBootstrap = [
  'bootstrap_dns:',
  '    - 127.0.0.1:5336',
  '',
  '  # Sin resolutores de respaldo directos (fail-closed).',
  '  fallback_dns: []'
].join('\n');
yaml = yaml.replace(/bootstrap_dns:[\s\S]*?fallback_dns:\s*\[[^\]]*\]/, newBootstrap);

// 4. Block High-Risk Malicious TLDs in user_rules (idempotent)
const highRiskTldRules = `  # Bloqueo de TLDs de Alto Riesgo (Phishing, Malware, Spoofing)
  - '||*.zip^$deny'
  - '||*.mov^$deny'
  - '||*.country^$deny'
  - '||*.kim^$deny'
  - '||*.science^$deny'
  - '||*.gdn^$deny'
  - '||*.click^$deny'
  - '||*.link^$deny'
  - '||*.work^$deny'
  - '||*.men^$deny'
  - '||*.stream^$deny'
  - '||*.mom^$deny'
`;
if (!yaml.includes("||*.zip^$deny")) {
  yaml = yaml.replace(/^user_rules:\r?\n/m, `user_rules:\n${highRiskTldRules}`);
}

fs.writeFileSync(CONFIG_PATH, yaml, 'utf8');
console.log(`AdGuardHome.yaml at ${CONFIG_PATH} updated with Local TLS, Amnesic Querylog, and High-Risk TLD blocks.`);
