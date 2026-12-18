# Troubleshooting

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## No Internet after installing

1. Check that AdGuard answers:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Run the failsafe with tracing:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. If the log says `EMERGENCY MODE`, DNS is already on `1.1.1.1` and the
   anti-leak rules are off: you have your network back. Check why AdGuard does not
   start (`AdGuardHome.log`).

## "Port 53 in use" or AdGuard does not start

`SharedAccess` (ICS) hijacks the port. The installer neutralizes it; if something
re-enables it (an update, the mobile hotspot), run again:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Warning: with `SharedAccess` disabled, the **Windows mobile hotspot does not
work**. USB tethering does.

## DNS works but `.onion` domains do not

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

If there is no endpoint, the `torrc` has no `DNSPort`. Copy
`config/torrc.template` and restart Tor.

## Tor connects but latency is very high

That is expected: every cold query crosses three hops. Verify that AdGuard's
cache is active and that `MaxCircuitDirtiness` is not too low (1800 s is the
recommended value). If the ISP throttles Tor, enable bridges in the `torrc`.

## The sentinel does not start or restarts in a loop

The watchdog no longer relaunches it when credentials are missing. Check:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Typical causes:

| Symptom in the log | Cause | Solution |
|---|---|---|
| `missing ADGUARD_PASSWORD` | `.env` absent or empty | Create `config/.env` from `.env.example` |
| `AI_MODE=aggregate without GEMINI_API_KEY` | Key missing | Set the key or `AI_MODE=off` |
| `No launcher` in `watchdog.log` | The `.cmd` files were not copied | Run the installer again |

## Many accumulated `wscript.exe` processes

That was the 1.0.0 bug: the watchdog launched a new launcher every 30 s without
checking whether one was already in flight. Version 2.0.0 avoids it with in-flight
launcher detection and a 5-minute cooldown. To clean up the remaining ones:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome or Edge ignore filtering

They have their own DoH. Apply the policy and check in `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## The suite says WARNING on the decoy check

If the decoy was launched by SYSTEM, its command line is not readable without
elevation. It is a **warning**, not a real failure: run the suite as
administrator.

## I want to undo everything

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

It keeps configuration, logs and backups unless you add `-RemoveData`.

## The watchdog does not update the heartbeat (test 13)

If `watchdog.heartbeat` is hours or days old, check the task and its identity:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard runs a `permcheck` that can remove SYSTEM from the directory ACL. That is
why the watchdog must run with the administrator user account in S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

If the file cannot be read/written, repair its ACL from an elevated console:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Do not register the watchdog as SYSTEM again: the ACL can remove it on the next
AdGuard start.

## Wi-Fi or IPv6 still use the router

If an interface keeps `192.168.0.1` or an IPv6 DNS `fec0:...`, the problem is not
in AdGuard but in the adapter configuration. Check every interface, including
virtual and disconnected ones:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

In an **elevated** console, reapply the failsafe:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

The correct state is `127.0.0.1` for IPv4 on every non-loopback interface with an
IP address. If the IPv6 stack is enabled, add `::1` and check 17 performs a real
IPv6 query. If it is disabled by policy (`DisabledComponents=255`), there is no
IPv6 address to configure and the suite accepts IPv4 as the complete state.
Detail: [docs/DNS-ALL-INTERFACES-2026-11-28.en.md](DNS-ALL-INTERFACES-2026-11-28.en.md).

## DNS goes back to 127.0.0.1 on its own

That is the expected behaviour of the `AdGuardHome_DNS_Failsafe` failsafe: if
AdGuard answers, it adopts `127.0.0.1` so the system is never left without DNS.
It is neither a leak nor a failure of test 17.

The `AdGuard_Block_Outbound_DNS_UDP` and `AdGuard_Block_Outbound_DNS_TCP` rules
block port 53 for **any** program (`Program=Any`), including the router. That is
why DHCP (`192.168.0.1`) does not resolve; the only functional state is
`127.0.0.1`. Check with:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

The `test-dhcp-mode.ps1` script is a diagnostic: it temporarily disables the DNS
53 rules, measures DHCP and **restores only** `127.0.0.1`, the rules and the
tasks. Do not use it as a permanent configuration. To set DNS deliberately use:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

On this network the router rejects DNS even with the rules disabled, so DHCP does
not resolve. Do not open port 53 hoping to fix it.

## NetBIOS is still at 1/2 after hardening

The registry is already at `NetbiosOptions=2`, but the adapter can keep the
previous state until reboot. Run `harden-network-protocols.ps1` and reboot
Windows; there is no need to run the hardening again.

## Access denied to fortress.manifest.json (test 21)

The manifest contains no secrets and must be readable without elevation. In an
elevated console:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Regenerate the manifest after changing scripts; otherwise test 21 will also fail
with an outdated hash.

## Tor blocked: bridges (`tor-bridges.ps1`)

If Tor's bootstrap stalls or exit probes fail persistently:

```powershell
# Diagnostics and torrc validation
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Ensure ControlPort 9051 if missing from torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Dry-run and apply snowflake (or obfs4 with -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revert bridges
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Alerts not arriving (`fortress-alerts.ps1`)

1. Check current status (tokens stay masked):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Confirm `ALERTS_ENABLED=1` is set in `config\.env`.
3. `NTFY_URL` only accepts `https://` or `http://127.0.0.1` / `http://localhost`
   (external plain HTTP URLs are rejected so host metadata is never sent in the
   clear).
4. If an alert was skipped as `rate-limited`, it is still within
   `ALERT_MIN_INTERVAL` (default 300 s per code).

## Rotation rolled back (`rotate-upstream.ps1`)

If `rotate-upstream.ps1` rolls back (`rolledBack=true` in
`data\upstream-rotation.state.json`), the `.bak-rotation-*` backup was restored
automatically because `--check-config`, a YAML invariant or the post-switch
`127.0.0.1:53` probe failed. Inspect candidates and dry-run without writing:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## A legitimate website shows `ERR_ADDRESS_INVALID` (e.g. `netflix.com`)

Snort runs in passive IDS mode and does **not** drop traffic. If the browser displays `ERR_ADDRESS_INVALID`, AdGuard Home is returning `0.0.0.0` because that service is enabled under `filtering.blocked_services.ids` or matched by a block rule in `C:\AdGuardHome\AdGuardHome.yaml`.

1. Inspect the block reason in the web panel (`http://127.0.0.1:3000` -> *Filters -> Blocked services* or *Query log*).
2. Unblock the service if needed, flush the Windows DNS cache (`Clear-DnsClientCache`), and hard-reload (`Ctrl+F5`).

## `snort.exe -V` or `SnortIDS` fails due to 32-bit DLLs or `Npcap`

The official Snort 2.9.20 Win64 installer ships 32-bit WinPcap DLLs (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) inside `C:\Snort\bin\`. Run `scripts\setup-snort.ps1` (or move them to `C:\Snort\bin\legacy-x86-winpcap-bak\` and prepend `C:\Windows\System32\Npcap` to the machine `PATH`) without touching `WinDivert`.

To verify the full IDS + Fortress stack in 1 click, double-click `COMPROBAR_SNORT.cmd` (or run `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Using The Fortress in Universities, Workplaces and with a VPN

Connecting a **The Fortress** host on an institutional network (university campus, *eduroam*, hospital, corporate office) or combining it with a **VPN** (institutional or commercial) creates specific interactions between the local Windows Filtering Platform (WFP) rules, Tor/`WinDivert` tunnels and virtual network adapters. Below is the exact layer-by-layer breakdown when Internet access drops in those environments.

```mermaid
flowchart TD
    Net["🏫 University / Corporate Network or VPN"] --> Gate{"Captive portal or Tor/53 block?"}
    Gate -->|"Captive portal / No pre-login Internet"| Fail1["⚠️ Failsafe sees 127.0.0.1:53 TCP alive<br/>Does NOT trigger EMERGENCY; Firewall blocks :53 DHCP"]
    Gate -->|"NGFW Firewall blocks Tor or UDP :53"| Fail2["⚠️ Tor 9050 or Unbound 5335 blocked<br/>Bridge 5336 returns SERVFAIL"]
    Gate -->|"Split-DNS VPN or Kill-Switch active"| Fail3["⚠️ failsafe/analyzer force 127.0.0.1 on VPN NIC<br/>:53/NRPT block breaks intranet or Kill-Switch"]
    Gate -->|"HaGeZi Filter + GoodbyeDPI MTU"| Fail4["⚠️ filter_52 blocks VPN host or WinDivert<br/>fragments low-MTU VPN packets"]
```

### Scenario 1: Internet outage at a university / institution using Fortress DNS alone

Even when **no VPN** is active yet, Internet access can drop on a campus Wi-Fi or wired port for five specific technical reasons:

1. **Captive portal closed-loop deadlock (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` verifies AdGuard health via a TCP socket check to `127.0.0.1:53` (`Test-AdGuard53`), not by resolving external domains (specifically to avoid false positives when a single upstream stalls).
   - Because `AdGuardHome.exe` remains up locally, failsafe **does NOT enter `EMERGENCY MODE`**: it keeps `127.0.0.1` on the Wi-Fi adapter and keeps `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) enabled.
   - The campus gateway intercepts or requires its internal DHCP DNS (`10.x.x.x` / `172.16.x.x`) to resolve the sign-in portal before allowing outbound traffic. Meanwhile Tor (`9050`) cannot bootstrap -> `doh-tor-bridge.js` (`5336`) returns `SERVFAIL`, and Windows cannot resolve the portal over plain UDP `:53` because the firewall blocks it.
2. **Campus firewall blocking direct Tor nodes or public DoH IPs**:
   - Institutional NGFWs/IPS often block Tor directory/OR ports (`9001`, `9030`, Tor TLS fingerprints) and known DoH IP addresses.
   - Symptom: Windows shows limited or *No Internet*; `127.0.0.1:53` answers locally, but uncached queries time out (`upstream_timeout: 5s` in `AdGuardHome.yaml` expires even before `doh-tor-bridge.js`'s `12s` timeout).
   - Fix: enable **Tor bridges (`snowflake` or `obfs4`)** via `scripts\tor-bridges.ps1` and switch to the **`censorship`** profile (`upstream_timeout: 10s`).
3. **Institutional TLS inspection (MITM proxy) or mandatory WPAD/PAC proxy**:
   - `doh-tor-bridge.js` strictly validates the TLS certificate against `dns.quad9.net` / `cloudflare-dns.com` over fixed IPs via SOCKS5. If the campus forces an HTTPS MITM proxy before outside access, strict TLS validation fails closed unless Tor bridges bypass the proxy.
   - In addition, `scripts/harden-network-protocols.ps1` sets `AutoDetect = 0` and `DisableWpad = 1`: if the institution requires WPAD/PAC autodiscovery for web access, browsers will stall even when DNS works.
4. **Using the `privacy` profile (recursive Unbound `:5335`)**:
   - `privacy` sends direct cleartext `53/UDP` queries from Unbound to root/TLD/authoritative nameservers. Virtually all campus and public networks block direct outbound `53/UDP` outside their own DHCP DNS resolvers, causing immediate total `SERVFAIL` until switching back to `tor`.
5. **`GoodbyeDPI` (`WinDivert64.sys`) clashing with 802.1X NAC or strict middleboxes**:
   - Networks using NAC agents or DPI middleboxes that reject split TCP `ClientHello` / TTL tricks can silently drop HTTPS connections (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) right after DNS resolution succeeds.

### Scenario 2: Internet outage when combining a VPN + The Fortress DNS

Enabling a **VPN** (institutional such as *Cisco AnyConnect*, *Palo Alto GlobalProtect*, *FortiClient*, *OpenVPN*, *WireGuard*; or commercial such as *Mullvad*, *ProtonVPN*, *Tailscale*) on top of **The Fortress** can trigger **seven colliding failure mechanisms** that sever both campus intranet and the public Internet:

1. **Virtual VPN adapter overwritten back to `127.0.0.1` by `failsafe-dns.ps1` and `fortress-analyzer.ps1`**:
   - Both `Get-TargetAdapters` (`failsafe-dns.ps1`) and `Get-FortressAdapters` (`fortress-analyzer.ps1`) match all adapters (`Get-NetAdapter -IncludeHidden`) that carry an IP and are not named `*Loopback*` — which **captures every virtual VPN NIC** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - Every `1–2 minutes` they rewrite the VPN adapter DNS back to `127.0.0.1` (`::1`) and re-enable `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Split-DNS, Campus Intranet and Windows NRPT breakage**:
   - University/corporate VPNs push private DNS servers (`10.x.x.x` / `172.16.x.x`) and Windows **NRPT** (*Name Resolution Policy Table*) rules for internal suffixes (`*.uni.local`, campus portals).
   - Once the VPN adapter is forced to `127.0.0.1`, AdGuard forwards those internal hostnames through Tor to Quad9/Cloudflare (`NXDOMAIN`). If Windows routes them via NRPT directly toward the VPN's `53/UDP/TCP` DNS, `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) drops them silently. Many VPN clients detect DNS failure or policy tampering and **tear down the tunnel or lock all traffic**.
3. **Direct collision with commercial Full-Tunnel VPN Kill-Switches / WFP rules**:
   - Commercial VPN anti-leak rules often block local loopback DNS `127.0.0.1:53` or non-tunnel packets, while Fortress WFP rules (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) block the VPN provider's DNS servers. Both firewalls drop each other's DNS (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **VPN endpoint blocked by `HaGeZi filter_52`**:
   - `config/AdGuardHome.template.yaml` enables **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)** by default. When a VPN client resolves its gateway hostname (`vpn.university.edu` or commercial relays) via AdGuard Home, that list can return `0.0.0.0` / `NXDOMAIN` and block the tunnel from connecting or reconnecting.
5. **Tor-over-VPN circuit rebuild and timeout mismatch (`5s` vs `12s`)**:
   - Toggling a VPN changes Windows' default route while `tor.exe` (`9050`) holds sockets bound to the prior link -> Tor must rebuild 3-hop circuits *inside* the VPN tunnel (10–30 s). AdGuard's `upstream_timeout: 5s` expires before `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) returns an answer, flooding queries with `SERVFAIL`.
6. **Double fragmentation (`GoodbyeDPI` + lower VPN MTU)**:
   - WireGuard (`MTU ~1420`) and OpenVPN/IPsec (`MTU 1280–1380`) shrink payload sizes. Combining that with `WinDivert` TCP header splitting/window tampering causes stalled TLS handshakes (`ERR_CONNECTION_TIMED_OUT`).
7. **Subnet collision with Tor `VirtualAddrNetworkIPv4 10.192.0.0/10`**:
   - In `config/torrc.template`, Tor maps `.onion` services inside `10.192.0.0/10` (`10.192.0.0`–`10.255.255.255`). If the campus network or VPN pool allocates addresses inside that range, routing collides with Tor's virtual subnet.

### Diagnostics in university or VPN environments

Run these commands in **elevated PowerShell (Administrator)**:

```powershell
# 1. Inspect DNS assigned to every interface (including hidden/VPN adapters)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Inspect institutional NRPT rules and default routes
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Inspect DoH/Tor bridge, analyzer and failsafe logs
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Isolate whether the failure is DNS, Tor exit or TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### Safe operation and remediation procedures

#### Option A: Coexistence keeping AdGuard + Tor active (Split-DNS campus VPN or censored Wi-Fi)

1. Allowlist your institutional VPN gateway in AdGuard *Custom filtering rules* (`http://127.0.0.1:3000`) so `HaGeZi filter_52` never blocks it:
   ```adblock
   @@||vpn.your-university.edu^$important
   ```
2. Switch to the `censorship` profile (`upstream_timeout: 10s`) and enable `snowflake` bridges if Tor relays are blocked:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. If HTTPS pages hang on campus Wi-Fi or over VPN while DNS works, pause only `GoodbyeDPI` (DNS over Tor remains active):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. If the institutional LAN/VPN uses `10.192.0.0/10`, change `VirtualAddrNetworkIPv4` in `%APPDATA%\tor\torrc` (or `C:\AdGuardHome\tor\torrc`) to `172.16.0.0/12` and restart `tor`.

#### Option B: Clean temporary pause (captive portals, mandatory WPAD/PAC or incompatible Kill-Switch VPN)

> **Important:** Running `failsafe-dns.ps1 -Restore` alone is not enough, because `AdGuardHome_Fortress_Analyzer` (1 min), `AdGuardHome_Fortress_Failsafe` (2 min), `AdGuardHome_Fortress_Watchdog` (5 min) and `AdGuardHome_Fortress_Guard` (10 min) will automatically restore `127.0.0.1` and the firewall rules within minutes.

**1. Pause The Fortress cleanly while authenticating or using an incompatible VPN:**
```powershell
$fortressTasks = @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)
foreach ($t in $fortressTasks) {
  Stop-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
  Disable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
}
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
  Where-Object { $_.CommandLine -like '*watchdog.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

# Reset adapters to automatic DHCP DNS and disable WFP anti-leak rules
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Only if the campus mandates WPAD / PAC proxy autodiscovery:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. Re-arm The Fortress after finishing (post captive-portal login or after disconnecting VPN):**
```powershell
foreach ($t in @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)) {
  Enable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
  Start-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
}
# If you ran network -Undo earlier:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## Extended catalog of Internet outage causes

Beyond university and VPN environments, the matrix below covers all other known causes of total or partial Internet loss on Windows 11/10 with this stack:

| Cause of outage | Typical symptom | Exact diagnosis | Resolution |
|---|---|---|---|
| **Captive portal (hotel, airport, train, hospital)** | Wi-Fi shows "Connected, no Internet"; login portal never opens. | `failsafe-dns.ps1` sees TCP `127.0.0.1:53` open and keeps `:53/UDP` blocked toward router DHCP. | Use **Option B (Clean temporary pause)** above to log in, then re-arm. |
| **System clock drift (NTP blocked / dead CMOS / dual-boot)** | Nearly **all** domains return `SERVFAIL` and Tor refuses to bootstrap despite working link. | Check `Get-Date` and `w32tm /query /status`. Tor rejects skewed consensus timestamps and DNSSEC (`enable_dnssec: true`) treats valid `RRSIG` signatures as expired. | Force clock sync (`w32tm /resync /force` or Windows Date & Time settings) and restart `tor` and `AdGuardHome`. |
| **`privacy` profile (Unbound `5335`) blocked by ISP/public `:53` filter** | Internet drops immediately after switching to `-Profile privacy`, works on `tor`. | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` times out because upstream direct `53/UDP` is blocked. | Switch back to `tor`: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **IPv6-only networks or rogue RDNSS (`fec0:...`) vs `aaaa_disabled: true`** | Mobile tethering or IPv6-only campus provides only IPv6 connectivity or forces ISP IPv6 DNS. | `Get-DnsClientServerAddress -AddressFamily IPv6` shows foreign DNS or IPv4 default route is absent in `Get-NetRoute`. | Review `ClientUseIPv6` in `torrc` and `aaaa_disabled` in `AdGuardHome.yaml`, or temporarily pause via Option B. |
| **Sleep/hibernation or Wi-Fi <-> USB Dock/Tether switch (`Wi-Fi 2`, `Ethernet 2`)** | After waking up or switching NICs, queries hang for 30–90 s or fail continuously. | `watchdog.ps1` only syncs `bind_hosts` for literal `Wi-Fi` and `Ethernet` aliases, and stale TCP/HTTP2 sockets stay open inside Tor and `doh-tor-bridge.js`. | `Restart-Service tor -Force`, restart `AdGuardHome_Fortress_DoHBridge`, run `Clear-DnsClientCache` and `brave://restart` / `chrome://restart`. |
| **DoH/Tor bridge `5336` down or queued out** | `AdGuardHome` answers `:53` TCP, but all uncached domains return `SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336` fails or `C:\AdGuardHome\doh-bridge.log` shows repeated SOCKS5/TLS errors. | Run `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` or restart `AdGuardHome_Fortress_DoHBridge`. |
| **Manual/unexpected `AdGuardHome` crash inside the 2-min failsafe window** | Browsing stops right after AdGuard stops until the next failsafe cycle runs. | `Get-Service AdGuardHome` is `Stopped` while `AdGuard_Block_Outbound_DNS_UDP/TCP` remain enabled. | Run `Start-Service AdGuardHome` or trigger `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace`. |
| **`GoodbyeDPI` incompatible with EDR, anti-cheat or strict ISP DPI** | `Resolve-DnsName github.com -Server 127.0.0.1` succeeds, yet browsers hang (`ERR_CONNECTION_RESET`). | Stopping `GoodbyeDPI` immediately restores page loads. | `Stop-Service GoodbyeDPI -Force` (keeps full DNS-over-Tor protection active). |
| **Selective false blocks (`ERR_ADDRESS_INVALID` / HaGeZi / AI Sentinel)** | Specific legitimate services or CDNs fail to load while others work. | Check *Query log* at `http://127.0.0.1:3000` for `0.0.0.0` (`blocked_services`) or dynamic quarantine rules from `ai_dns_guard.js`. | Unblock the service or add `@@||domain^$important`, then run `Clear-DnsClientCache` and `Ctrl+F5`. |
| **Dead Tor Entry Guard or ISP throttling** | `tor` is `Running` on `9050`, yet `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` fails repeatedly. | `scripts\tor-bridges.ps1 -Check` reports persistent exit failures. | Rotate circuits (`SIGNAL NEWNYM`) or enable `snowflake`/`obfs4`: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Zero-Trust Verification (proving nothing is faked)

To verify empirically and independently (beyond `test_fortress.ps1` and `verify_snort.ps1`) that the firewall blocks real `8.8.8.8`/`853` leaks, DNSSEC rejects `dnssec-failed.org`, Tor actually tunnels traffic off your ISP, `alert.ids` grows byte-by-byte on real frames, and the Watchdog revives killed services in `< 40 s`, follow the 8 tests in **[VERIFICACION-CERO-CONFIANZA.en.md](VERIFICACION-CERO-CONFIANZA.en.md)**.
