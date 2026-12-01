const fs = require('fs');
const path = require('path');

function parseTopLevelSections(yamlText) {
  const lines = String(yamlText || '').split(/\r?\n/);
  const sections = new Map();
  const order = [];
  let pendingComments = [];
  let currentKey = null;
  let currentLines = [];

  function flushCurrent() {
    if (!currentKey) return;
    while (currentLines.length > 0 && currentLines[currentLines.length - 1].trim() === '') {
      currentLines.pop();
    }
    sections.set(currentKey, currentLines.join('\n'));
    if (!order.includes(currentKey)) order.push(currentKey);
  }

  for (const line of lines) {
    const keyMatch = line.match(/^([A-Za-z0-9_]+):(?:\s.*)?$/);
    if (keyMatch) {
      flushCurrent();
      currentKey = keyMatch[1];
      currentLines = [...pendingComments, line];
      pendingComments = [];
      continue;
    }
    if (/^#/.test(line)) {
      pendingComments.push(line);
      continue;
    }
    if (line.trim() === '' && pendingComments.length > 0) {
      pendingComments.push(line);
      continue;
    }
    if (pendingComments.length > 0) {
      if (currentKey) currentLines.push(...pendingComments);
      pendingComments = [];
    }
    if (currentKey) {
      currentLines.push(line);
    }
  }
  flushCurrent();
  return { sections, order };
}

function buildGeneratedConfig(originalText) {
  const { sections, order } = parseTopLevelSections(originalText);

  const defaultHead = [
    'schema_version: 35',
    'http:',
    '  pprof:',
    '    port: 6060',
    '    enabled: false',
    '  doh:',
    '    routes:',
    '      - GET /dns-query',
    '      - POST /dns-query',
    '      - GET /dns-query/{ClientID}',
    '      - POST /dns-query/{ClientID}',
    '    insecure_enabled: false',
    '  address: 127.0.0.1:3000',
    '  session_ttl: 24h',
    'users:',
    '  - name: admin',
    '    password: __ADMIN_BCRYPT_PASSWORD_HASH__',
    'auth_attempts: 3',
    'block_auth_min: 30',
    'http_proxy: socks5://127.0.0.1:9050',
    'language: es',
    'theme: dark'
  ].join('\n');

  const headKeys = ['log', 'schema_version', 'http', 'users', 'auth_attempts', 'block_auth_min', 'http_proxy', 'language', 'theme'];
  const extractedHead = headKeys.filter((k) => sections.has(k)).map((k) => sections.get(k));
  const head = extractedHead.length >= 3 ? extractedHead.join('\n\n') : defaultHead;

const newDns = `dns:
  bind_hosts:
    - 127.0.0.1
    - ::1
  port: 53
  anonymize_client_ip: true
  ratelimit: 40
  ratelimit_subnet_len_ipv4: 24
  ratelimit_subnet_len_ipv6: 56
  ratelimit_whitelist:
    - 127.0.0.1
    - ::1
  refuse_any: true
  # >>> FORTRESS-UPSTREAM >>>
  upstream_dns:
    - 127.0.0.1:5336
    - '[/onion/]127.0.0.1:5350'
  upstream_dns_file: ""
  bootstrap_dns:
    - 127.0.0.1:5336
  fallback_dns: []
  upstream_mode: parallel
  fastest_timeout: 1s
  # <<< FORTRESS-UPSTREAM <<<
  allowed_clients: []
  disallowed_clients: []
  blocked_hosts:
    - version.bind
    - id.server
    - hostname.bind
    - version.server
    - authors.bind
  trusted_proxies:
    - 127.0.0.0/8
    - ::1/128
  cache_enabled: true
  cache_size: 33554432
  cache_ttl_min: 300
  cache_ttl_max: 86400
  cache_optimistic: true
  cache_optimistic_answer_ttl: 60s
  cache_optimistic_max_age: 24h
  bogus_nxdomain: []
  aaaa_disabled: true
  enable_dnssec: true
  edns_client_subnet:
    custom_ip: ""
    enabled: false
    use_custom: false
  max_goroutines: 300
  handle_ddr: false
  ipset: []
  ipset_file: ""
  bootstrap_prefer_ipv6: false
  upstream_timeout: 5s
  private_networks:
    - 127.0.0.0/8
    - 10.0.0.0/8
    - 172.16.0.0/12
    - 192.168.0.0/16
    - 169.254.0.0/16
    - 100.64.0.0/10
    - fd00::/8
    - fe80::/10
    - ::1/128
  use_private_ptr_resolvers: false
  local_ptr_upstreams: []
  use_dns64: false
  dns64_prefixes: []
  serve_http3: false
  use_http3_upstreams: false
  serve_plain_dns: true
  hostsfile_enabled: false
  pending_requests:
    enabled: true`;

  const defaultTls = [
    'tls:',
    '  enabled: false',
    '  server_name: "adguard.home"',
    '  force_https: false',
    '  port_https: 443',
    '  port_dns_over_tls: 853',
    '  port_dns_over_quic: 853',
    '  port_dnscrypt: 0',
    '  dnscrypt_config_file: ""',
    '  certificate_chain: ""',
    '  private_key: ""',
    '  certificate_path: ""',
    '  private_key_path: ""',
    '  strict_sni_check: false'
  ].join('\n');

  const defaultQuerylog = [
    'querylog:',
    '  dir_path: ""',
    '  ignored:',
    '    - arpa',
    '    - local',
    '    - home',
    '    - lan',
    '  interval: 1h',
    '  size_memory: 500',
    '  enabled: true',
    '  ignored_enabled: true',
    '  file_enabled: false'
  ].join('\n');

  const defaultStatistics = [
    'statistics:',
    '  dir_path: ""',
    '  ignored: []',
    '  interval: 24h',
    '  enabled: true',
    '  ignored_enabled: false'
  ].join('\n');

  const middle = [
    sections.get('tls') || defaultTls,
    sections.get('querylog') || defaultQuerylog,
    sections.get('statistics') || defaultStatistics
  ].join('\n\n');

const newFilters = `filters:
  - enabled: true
    url: https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/pro.plus.plus.txt
    name: HaGeZi Pro++ (Ultimate Protection)
    id: 1788277954
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_52.txt
    name: HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass
    id: 1788277986
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_44.txt
    name: HaGeZi Threat Intelligence Feeds
    id: 1788277988
  - enabled: true
    url: https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/dyndns.txt
    name: HaGeZi Dynamic DNS (DynDNS) Blocklist
    id: 1788278001
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_55.txt
    name: HaGeZi Badware Hoster Blocklist
    id: 1788277985
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_56.txt
    name: HaGeZi The World Most Abused TLDs
    id: 1788277987
  - enabled: true
    url: https://threatfox.abuse.ch/downloads/hostfile/
    name: ThreatFox Malware & Botnet C2 (abuse.ch)
    id: 1788278002
  - enabled: true
    url: https://urlhaus.abuse.ch/downloads/hostfile/
    name: Malicious URL Blocklist (URLhaus)
    id: 4
  - enabled: true
    url: https://phishing.army/download/phishing_army_blocklist_extended.txt
    name: Phishing Army Extended
    id: 6
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_30.txt
    name: Phishing URL Blocklist (PhishTank and OpenPhish)
    id: 1788277983
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_12.txt
    name: Dandelion Sprout Anti-Malware List
    id: 1788277984
  - enabled: true
    url: https://raw.githubusercontent.com/crazy-max/WindowsSpyBlocker/master/data/hosts/spy.txt
    name: WindowsSpyBlocker (Telemetry & Spy)
    id: 12
  - enabled: true
    url: https://big.oisd.nl
    name: OISD Big (Zero False-Positive Protection)
    id: 1788278003
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt
    name: AdGuard DNS filter
    id: 1
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_3.txt
    name: AdGuard Tracking Protection Filter
    id: 3
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_50.txt
    name: uBlock₀ filters – Badware risks
    id: 1788277996
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_42.txt
    name: ShadowWhisperer Malware List
    id: 1788277993
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_31.txt
    name: Stalkerware Indicators List
    id: 1788277994
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_9.txt
    name: The Big List of Hacked Malware Web Sites
    id: 1788277995
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_10.txt
    name: Scam Blocklist by DurableNapkin
    id: 1788277992
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_8.txt
    name: NoCoin Filter List (Anti-Cryptomining)
    id: 1788277990
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_68.txt
    name: HaGeZi URL Shortener Blocklist
    id: 1788277989
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_45.txt
    name: HaGeZi Allowlist Referral
    id: 1788277955
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_67.txt
    name: HaGeZi Apple Tracker Blocklist
    id: 1788277957
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_47.txt
    name: HaGeZi Gambling Blocklist
    id: 1788277958
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_66.txt
    name: HaGeZi OPPO & Realme Tracker Blocklist
    id: 1788277959
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_61.txt
    name: HaGeZi Samsung Tracker Blocklist
    id: 1788277960
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_65.txt
    name: HaGeZi Vivo Tracker Blocklist
    id: 1788277961
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_63.txt
    name: HaGeZi Windows/Office Tracker Blocklist
    id: 1788277962
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_60.txt
    name: HaGeZi Xiaomi Tracker Blocklist
    id: 1788277963
  - enabled: true
    url: https://adguardteam.github.io/HostlistsRegistry/assets/filter_7.txt
    name: Perflyst and Dandelion Sprout Smart-TV Blocklist
    id: 1788277965`;

const whitelist = 'whitelist_filters: []';

const newUserRules = `user_rules:
  - '@@||steamrip.com^'
  - '@@||pivigames.blog^'
  - '@@||elenemigos.com^'
  - '@@||zonaleros.com^'
  - '@@||filekeeper.net^'
  - '@@||router.parklogic.com^'
  - '@@||accounts.google.com^$important'
  - '@@||oauth2.googleapis.com^$important'
  - '@@||www.gstatic.com^$important'
  - '@@||gstatic.com^$important'
  - '@@||www.google.com^$important'
  - '@@||google.com^$important'
  - '@@||googleusercontent.com^$important'
  - '@@||googleapis.com^$important'
  - '@@||daily-cloudcode-pa.googleapis.com^$important'
  - '@@||antigravity.google^$important'
  - '@@||gemini.google.com^$important'
  - '||use-application-dns.net^$dnsrewrite=NXDOMAIN'
  - '||mask.icloud.com^$dnsrewrite=NXDOMAIN'
  - '||mask-h2.icloud.com^$dnsrewrite=NXDOMAIN'
  - '||events.data.microsoft.com^'
  - '||mobile.events.data.microsoft.com^'
  - '||self.events.data.microsoft.com^'
  - '||v10.events.data.microsoft.com^'
  - '||v20.events.data.microsoft.com^'
  - '||browser.events.data.microsoft.com^'
  - '||watson.telemetry.microsoft.com^'
  - '||activity.windows.com^'
  - '||telemetry.microsoft.com^'
  - '||diagnostics.support.microsoft.com^'
  - '||settings-win.data.microsoft.com^'
  - '||feedback.windows.com^'
  - '||cortana.ai^'
  - '||search.msn.com^'
  - '||nexusrules.office.net^'
  - '||telecommand.telemetry.microsoft.com^'
  - '||telecommand.telemetry.microsoft.com.nsatc.net^'
  - '||onesettings-db5p.metron.live.com.nsatc.net^'
  - '||msedge.api.cdp.microsoft.com^'
  - '||nf.smartscreen.microsoft.com^'
  - '||nimbus.bitdefender.net^'
  - '||catch-nimbus.bitdefender.net^$important'`;

  const handledKeys = new Set([
    'log', 'schema_version', 'http', 'users', 'auth_attempts', 'block_auth_min',
    'http_proxy', 'language', 'theme', 'dns', 'tls', 'querylog', 'statistics',
    'filters', 'whitelist_filters', 'user_rules'
  ]);
  const extraSections = order
    .filter((k) => !handledKeys.has(k))
    .map((k) => sections.get(k));

  const parts = [head, newDns, middle, newFilters, whitelist, newUserRules, ...extraSections];
  return parts.filter(Boolean).join('\n\n') + '\n';
}

if (require.main === module) {
  const ADGUARD_DIR = process.env.FORTRESS_DIR || 'C:\\AdGuardHome';
  const originalFile = process.env.CONFIG_SOURCE || process.argv[2] || path.join(ADGUARD_DIR, 'AdGuardHome.yaml');
  const targetFile = process.env.CONFIG_TARGET || process.argv[3] || path.join(ADGUARD_DIR, 'AdGuardHome_new.yaml');

  if (!fs.existsSync(originalFile)) {
    console.error(`❌ Error: Original configuration file not found at ${originalFile}`);
    console.error('Please provide a valid file via FORTRESS_DIR, CONFIG_SOURCE, or CLI argument.');
    process.exit(1);
  }
  if (path.resolve(originalFile) === path.resolve(targetFile)) {
    console.error('❌ Error: CONFIG_SOURCE and CONFIG_TARGET must be different files.');
    process.exit(1);
  }

  const original = fs.readFileSync(originalFile, 'utf8');
  const fullNewConfig = buildGeneratedConfig(original);
  fs.writeFileSync(targetFile, fullNewConfig, 'utf8');
  console.log(`Successfully written ${targetFile}`);
}

module.exports = {
  parseTopLevelSections,
  buildGeneratedConfig
};
