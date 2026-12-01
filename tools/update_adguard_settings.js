const fs = require('fs');
const path = require('path');

const ADGUARD_DIR = process.env.FORTRESS_DIR || 'C:\\AdGuardHome';
const configPath = process.env.CONFIG_PATH || path.join(ADGUARD_DIR, 'AdGuardHome.yaml');

if (!fs.existsSync(configPath)) {
  console.error(`❌ Error: Configuration file not found at ${configPath}`);
  process.exit(1);
}

let yaml = fs.readFileSync(configPath, 'utf8');

// Update ratelimit and whitelist
yaml = yaml.replace(/ratelimit: 0/, 'ratelimit: 40');
yaml = yaml.replace(
  /ratelimit_whitelist: \[\]/,
  'ratelimit_whitelist:\n    - 127.0.0.1\n    # Add your trusted local client IPs here, e.g.:\n    # - 192.168.1.100'
);

// Enforce loopback bootstrap_dns and fail-closed fallback_dns (no direct public DNS leaks)
const newBootstrap = [
  'bootstrap_dns:',
  '    - 127.0.0.1:5336',
  '',
  '  fallback_dns: []'
].join('\n');

yaml = yaml.replace(/bootstrap_dns:[\s\S]*?fallback_dns:\s*\[[^\]]*\]/, newBootstrap);

fs.writeFileSync(configPath, yaml, 'utf8');
console.log(`AdGuardHome.yaml at ${configPath} successfully updated with ratelimit and loopback Tor bootstrap.`);
